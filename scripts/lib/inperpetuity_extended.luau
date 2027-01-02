
local Ink=(function()
local shapes=if type(vise)=="table" then require("inperpetuity_handwriting")else require("./inperpetuity_handwriting")
local W,H=976,172
local pattern="[%z\1-\127\194-\244][\128-\191]*"
local palette={}
for k=0,47 do palette[string.char(33+k)]=string.char(9,8,6,math.round(k*255/47))end
for k=1,46 do palette[string.char(80+k)]=string.rep("\0",4*k)end
local decoded={}
local function mask(style,set,c)
local sheet=decoded[style]
if not sheet then sheet={}decoded[style]=sheet end
local m=sheet[c]
if not m then
local s=set[c]
if not s then return end
local a,w=s:byte(1,2)
local pixels=s:sub(3):gsub(".",palette)
local pitch=(w-33)*4
local first=pixels:find("[^%z]")
local top=if first then math.floor((first-1)/pitch)else 0
local bottom=if first then#pixels/pitch-math.floor((pixels:reverse():find("[^%z]")-1)/pitch)else 0
m={buffer.fromstring(pixels:sub(top*pitch+1,bottom*pitch)),(a-33)*(style%1000)/60,w-33,bottom-top,top}
sheet[c]=m
end
return m
end
local function compose(pixels,t,base)
buffer.fill(pixels,0,0)
for _,r in ipairs(t.rows)do
local f=r.font
local style=f.style*1000+f.size
local y=math.round(r.y-f.size*.09)+4-base
if y>=H or y+math.ceil(f.size*1.4)<=0 then continue end
local set=shapes[style]
if not set then return false end
local x=8+(W-16-t.cap)*.5
if r[3]then
local n=0
for c in r[1]:gmatch(pattern)do
local m=mask(style,set,c)
if not m then return false end
n+=m[2]
end
x+=(t.cap-n)*r[3]
end
for c in r[1]:gmatch(pattern)do
local m=mask(style,set,c)
if not m then return false end
local start=math.round(x)
x+=m[2]
if c==" " then continue end
if start<0 or start+m[3]>W then return false end
local pitch=m[3]*4
local size=math.min(m[3],math.round(x)-start)*4
local gy=y+m[5]
local dest=(start+gy*W)*4
for j=math.max(0,-gy),math.min(m[4],H-gy)-1 do
buffer.copy(pixels,dest+j*W*4,m[1],j*pitch,size)
end
end
end
return true
end
local function imprint()
local pixels=buffer.create(120*120*4)
local function paint(x,y,j,r,coverage)
if j==9 or(j==23 and r==27)then return end
local a=math.round(255*coverage*(.65+.09*(j%4)))
buffer.writeu32(pixels,(y*120+x)*4,0x091bc7+16777216*a)
end
for _,r in ipairs({22,27})do
local thick=if r==27 then 3 else 1.5
local inside,outside=2*r-thick-.5,2*r+thick+.5
for y=0,math.floor(outside-.5)do
local v=y+.5
local lo=math.floor(math.sqrt(math.max(0,inside^2-v^2)))
local hi=math.floor(math.sqrt(outside^2-v^2))
for x=lo,hi do
local u=x+.5
local coverage=math.clamp(thick+.5-math.abs(math.sqrt(u*u+v*v)-2*r),0,1)
local j=1+math.floor(math.atan2(v,u)*18/math.pi)
paint(60+x,60+y,j,r,coverage)
paint(59-x,60+y,19-j,r,coverage)
paint(59-x,59-y,18+j,r,coverage)
paint(60+x,59-y,37-j,r,coverage)
end
end
end
return pixels
end
local Ink={}
function Ink.bind(ui,front)
if not(ui.canvas_create and ui.canvas_update and ui.canvas_draw and ui.canvas_destroy)then return end
local slots={{},{}}
local pending,pixels,failed,covered
local stamp,wanted,ready
local function dropStamp()
if stamp then pcall(ui.canvas_destroy,stamp)end
stamp,wanted,ready=nil,nil,false
end
local function prepareStamp()
local handle=ui.canvas_create(120,120)
if type(handle)~="number" or handle<=0 then return false end
stamp=handle
return ui.canvas_update(stamp,imprint())
end
local function seal(x,y,scale)
if ready==nil then wanted=true end
if not ready then return false end
local ok,shown=pcall(ui.canvas_draw,stamp,x-30*scale,y-30*scale,60*scale,60*scale)
ready=ok and shown==true
return ready
end
local function release()
for _,item in ipairs(slots)do
for _,id in ipairs(item)do pcall(ui.canvas_destroy,id)end
table.clear(item)
end
dropStamp()
ready=nil
pixels=nil pending=nil covered=nil
end
local function prepare()
local item=pending
local k=item.ready+1
pixels=pixels or buffer.create(W*H*4)
if not compose(pixels,item.layout,(k-1)*H)then
item.unsupported=true pending=nil return
end
if not item[k]then
item[k]=ui.canvas_create(W,H)
if not item[k]and stamp then
dropStamp()
item[k]=ui.canvas_create(W,H)
end
local back=slots[2]
if not item[k]and#back>0 then
item[k]=table.remove(back)
back.ready=math.min(back.ready,#back)
end
end
if not item[k]or not ui.canvas_update(item[k],pixels)then
failed="upload" pending=nil return
end
item.ready=k
if k==item.count then pending=nil end
end
local function request(t)
if failed or not t or not t.rows or not t.rows[1]or t.used>H*4-10 then pending=nil return end
if slots[1].layout==t then return end
for k,item in ipairs(slots)do
local old=item.layout
if old and old.cache==t.cache and old.height==t.height and old.fontKey==t.fontKey
and old.measure==t.measure and old.scale==t.scale and not item.unsupported then
slots[1],slots[k]=item,slots[1]
item.layout=t
pending=if item.ready<item.count then item else nil
return
end
end
slots[1],slots[2]=slots[2],slots[1]
local item=slots[1]
if item.layout~=t then
item.layout=t item.ready=0 item.unsupported=nil
item.count=math.clamp(math.ceil((t.used+10)/H),1,4)
end
pending=if not item.unsupported and item.ready<item.count then item else nil
end
local function stage(part)
if part==1 and front then
local layout,hidden=front()
if not layout then
if failed=="upload" then release()failed=nil end
wanted=nil pending=nil return
end
request(layout)
covered=hidden and pending and pending.ready==0
end
if part==2 and not pending and wanted then
wanted=nil
local ok,value=pcall(prepareStamp)
if ok and value==true then ready=true else dropStamp()end
end
if pending and not covered then prepare()end
if pending then prepare()end
end
for part=1,2 do
ui.on_hud(function()
if not failed or(part==1 and failed=="upload")then
local ok=pcall(stage,part)
if not ok then failed="upload" pending=nil end
end
end)
end
local function show(t,x,y,scale)
if failed then return false end
for _,item in ipairs(slots)do
if item.layout~=t or item.ready~=item.count then continue end
local ox,oy=x-W*.5*scale,y-4*scale
for k=1,item.count do
local ok,shown=pcall(ui.canvas_draw,item[k],ox,oy+(k-1)*H*scale,W*scale,H*scale)
if not ok then failed="upload" pending=nil return false end
if not shown then return false end
end
return true
end
return false
end
return{request=request,show=show,release=release,seal=seal}
end
return Ink
end)()

local Sandbox=(function()
local B={}
local rows={
{"sbGod","Invincible guards","Your two active bodyguards ignore new damage. This does not revive a fallen hire or protect guards posted at a site."},
{"sbAmmo","Unlimited guard ammo","Active bodyguards have unlimited ammunition and never reload. Resourceful guards keep their usual perk when you switch this off."},
{"sbAim","Maximum guard accuracy","Set both bodyguards to 100 accuracy. They still need a clear shot and respect Hold fire."},
{"sbWin","Crew wins turf wars","Your crew wins attacks and defenses when a turf war resolves, even off screen. Raid costs and actual casualties still count. Other gangs fight normally."},
{"sbEmpty","Empty gang sites","Skip regular garrisons on fresh visits. Leave and return to see the change. Battles, active claims, contract actors and GTA bystanders are left alone."},
{"sbClaim","Guaranteed takeovers","Eligible takeovers succeed when you leave. You still need to defeat the leader or clear a vacant post and finish any site objectives."},
{"sbIncome","Double site income","Owned sites earn twice their usual gross income on future cycles. Contracts and pending payments stay unchanged."},
{"sbWages","Waive crew wages","Skip wages on new pay cycles. Signing fees and amounts already due still apply."},
{"sbTrust","Fast manager Trust","Managers gain Trust four times as fast on paid cycles. Home bonuses still apply. Trust stops at five."},
{"sbHome","Move home anytime","Skip the 24-hour wait between home moves. Sites in combat or changing hands stay locked."},
{false,"Reset sandbox","Switch off all sandbox assists for this campaign. Earned money, Trust, territory and other progress stay saved."},
}
B.count=#rows
function B.load(out,old)
for _,row in ipairs(rows)do
local k=row[1]
if k and old[k]==true then out[k]=true end
end
end
function B.view(v,w,ui)
v.title="Sandbox"
v.selected=ui.sandbox or ui.option
v.settings={}
v.sandbox=true
v.nav="Setting" v.tabs=false v.back="Options"
v.primary=if v.selected==B.count then "Reset" else "Toggle"
v.optionError=ui.optionError
if ui.sandbox then v.featureGroups={[1]="Bodyguards",[4]="Gang sites",[7]="Crew",[11]="Reset"}end
v.featureNote="Saved for this campaign. Turning assists off keeps your progress."
local o=w.options
for i,r in ipairs(rows)do
v.settings[i]={r[2],if not r[1]then "Reset" elseif o[r[1]]then "On" else "Off",r[3]}
end
end
function B.apply(ui,w,save)
local row=rows[ui.sandbox or ui.option]
if not row then return end
local old=w.options
local o=table.clone(old)
if row[1]then
o[row[1]]=if old[row[1]]then nil else true
else
for _,entry in ipairs(rows)do if entry[1]then o[entry[1]]=nil end end
end
w.options=o
if not save()then w.options=old ui.optionError=true return false end
return o.sbGod~=old.sbGod or o.sbAmmo~=old.sbAmmo or o.sbAim~=old.sbAim
end

function B.empty(w,i,scene)
return w.options and w.options.sbEmpty and i and w.bases[i]
and(not scene or scene.quiet or scene.i~=i)
and not(w.war and w.war.site==i)
and not(w.claim and w.claim.site==i)
and not(w.job and w.job.active and w.job.site==i)
and not w.bases[i].tasks
end
function B.guard(a,o,call,baseAim)
local h=a.h
if o and o.sbGod then
if a.sbDamage==nil then
local allowed=call("ENTITY::GET_ENTITY_CAN_BE_DAMAGED","h->b",h)
a.sbDamage=allowed~=false
if a.sbDamage then call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED","h,b->",h,false)end
end
elseif a.sbDamage~=nil then
if a.sbDamage then call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED","h,b->",h,true)end
a.sbDamage=nil
end
local infinite=if o and o.sbAmmo and not a.ammoPerk then true else nil
if a.sbRounds~=infinite then
call("WEAPON::_SET_PED_INFINITE_AMMO_ALL","h,b->",h,infinite==true)
call("WEAPON::_SET_PED_INFINITE_AMMO_CLIP","h,b->",h,infinite==true)
a.sbRounds=infinite
end
if o and o.sbAim then
if not a.sbAccuracy then
local prior=call("PED::GET_PED_ACCURACY","h->i32",h)
a.sbAccuracy=if type(prior)=="number" and prior>=0 and prior<=100 then prior else baseAim()
call("PED::SET_PED_ACCURACY","h,i32->",h,100)
end
elseif a.sbAccuracy then
call("PED::SET_PED_ACCURACY","h,i32->",h,a.sbAccuracy)
a.sbAccuracy=nil
end
end
return B
end)()

local Diagnostics=(function()
local Diagnostics={}
local panes={[1]=11,[3]=12,[4]=13,[5]=14,[6]=15,[7]=16}
local modules={InPerpetuity=1}
for i,key in ipairs({"content","crew","extended","gameplay","handwriting","letters","people","stories","words","world"})do
modules["inperpetuity_"..key]=i+1
end
local function trace(log,reason,emit)
local count=0
local last
local function frames(text)
if type(text)~="string" then return end
for source,line in text:sub(1,3072):gmatch("([%w_]+%.luau):(%d+)")do
local id=modules[source:sub(1,-6)]
if id and#line<=5 and tonumber(line)>0 and line:sub(1,1)~="0" then
local label=source..":"..line
if label~=last then
if count==0 and emit then
pcall(emit,"inperpetuity.diagnostics",{code=1000000+id*100000+tonumber(line)})
end
log("Trace "..label)
last=label
count+=1
if count>=6 then return end
end
end
end
end
frames(reason)
if count<6 and debug and type(debug.traceback)=="function" then frames(debug.traceback("",4))end
end
function Diagnostics.open(bus,log)
local d={}
local emit=bus and bus.emit
local now,nextBeat,nextScan=0,45000,0
local last={}
function d.note(code)
if not emit or type(code)~="number" or code<1 or code>28 or code%1~=0 then return end
if code==8 or code==9 or code==5 or code==24 or code==27 then
if last[code]and now-last[code]<15000 and now>=last[code]then return end
last[code]=now
end
return pcall(emit,"inperpetuity.diagnostics",{code=code})
end
local function handler(code)
return function(reason)
local recorded=d.note(code)
pcall(trace,log,reason,recorded and emit)
return reason
end
end
d.gameFault=handler(4)
d.drawFault=handler(5)
local screen=10
local job,raid,escort
function d.observe(rt,ui,w,t)
if not emit or type(t)~="number" then return end
if t<now then nextScan=0 nextBeat=t+45000 end
now=t
if now<nextScan then return end
nextScan=now+200
if now>=nextBeat then
if rt.ready then d.note(28)end
nextBeat=now+45000
end
local area=if not ui.open then 10 elseif ui.tabs then 17 else panes[ui.tab]or 17
if area~=screen then screen=area d.note(area)end
local current=w and w.job and w.job.active==true
local battle=rt.scene and rt.scene.battle~=nil and rt.scene.battle~=false
local count=if rt.guards then#rt.guards else 0
if current and not job then d.note(21)end
if battle and not raid then d.note(20)end
if count>0 and count~=escort then d.note(22)end
job,raid,escort=current,battle,count
end
return d
end
return Diagnostics
end)()

local Duty=(function()
local D={}
function D.at(rt,i)
if i==1 then return rt.guard end
return rt.guards and rt.guards[i]
end
function D.byHandle(rt,h)
if not rt or not h then return end
local a=rt.guard
if a and a.h==h then return a end
local b=rt.guards and rt.guards[2]
if b and b.h==h then return b end
end
function D.member(rt,a)
return a~=nil and(rt.guard==a or(rt.guards~=nil and rt.guards[2]==a))
end

function D.install(M,S)
function M.persist(w,p,save)
local current,site=M.find(w,p.uid)
local a=S.guard and S.guard.actor and S.guard.actor(p.uid)
if current~=p or site~=0 or p.fallen or not a or a.identity~=p
or a.needsAid or a.aidCheck or a.missing or a.killed or a.prone or a.down
or(p.guardReturn~=true and(a.playerHarm or(S.hostile and S.hostile(p.uid))))then
return false,"Choose an active bodyguard."
end
local old,stance=p.guardReturn,p.guardStance
if old~=true then
local n=0
for _,other in ipairs(w.crew)do if other.guardReturn==true then n+=1 end end
if n>=2 then return false,"Two bodyguards already set to return." end
end
p.guardReturn=if old==true then nil else true
p.guardStance=if p.guardReturn then(if a.holdFire then 1 else 0)+(if a.defensive then 2 else 0)else nil
local ok,done=pcall(save,true)
if not ok or not done then p.guardReturn,p.guardStance=old,stance return false,"Could not save. No change made." end
return true,if p.guardReturn then "Will return in free roam." else "Automatic return off."
end
end

function D.fade(rt,reason,delta)
if reason=="screen faded out" and rt.ready and rt.guard and not rt.blocked
and not rt.wallHeld and not(rt.scene and rt.scene.battle)then
rt.guardFade=(rt.guardFade or 0)+delta
return rt.guardFade<2
end
rt.guardFade=nil
return false
end

local empty=string.rep("\0",16)
function D.resume(w,rt,S,notify,call,deferGuard)
if rt.returnChecked or not S.guard or rt.car or rt.blocked or rt.noSave or rt.awaiting
or rt.hidden or not rt.ready or w.claim or w.transfer or(w.job and w.job.active)
or(rt.scene and rt.scene.battle)
or(S.enabled and not S.enabled(w,"sites"))then return end
if call then
local assigned=false
for _,p in ipairs(w.crew or{})do
if p.guardReturn==true then assigned=true break end
end
if assigned and(call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me)~=0
or call("PED::IS_PED_IN_COMBAT","h,h->b",rt.me,empty)~=false)then return end
end
rt.returnChecked=true
local count=0
for _,p in ipairs(w.crew or{})do
if p.guardReturn~=true then continue end
count+=1
if S.guard.active(p.uid)==p.uid then continue end
if p.fallen or count>2 or(S.runs and S.runs.busy(w,p.uid))
or(S.hostile and S.hostile(p.uid))then
p.guardReturn,p.guardStance=nil,nil
rt.dirtyAt=w.t
continue
end
local ok,why=S.guard.request(p)
if not ok then
if not(deferGuard and deferGuard(p.uid))then
p.guardReturn,p.guardStance=nil,nil
rt.dirtyAt=w.t
end
notify("Bodyguard",why or "Wait for them to be free.")
end
end
end
return D
end)()

local GuardGear=(function()
local parts={
[0x2E40179C]={bit=1,silencer=0x153ADEB3},-- Girardi AZ1200
[0x9B877501]={bit=2,silencer=0xE08CC7D5},-- Vom Feuer VF5
[0x298D4E30]={bit=4,silencer=0xF70AEB6B,stock=0x9BA8A4F5},-- Duke 556
}
local function mask(n)
return if type(n)=="number" and n>=0 and n<=7 and n%1==0 then n else 0
end
local function has(p,part)
return part and bit32.btest(mask(p.silencers),part.bit)or false
end
local function fitted(p,part)
return has(p,part)and bit32.btest(mask(p.silenced),part.bit)
end
local function component(call,obj,id)
local b=buffer.create(44)
for _,off in ipairs({8,12})do buffer.writeu32(b,off,1)end
buffer.writeu32(b,16,4)
buffer.writeu32(b,40,id)
call("WEAPON::_ADD_WEAPON_OBJECT_COMPONENTS","h,buf->b",obj,b)
end
local function fit(a,call,part,obj)
local function present(id)
return call("WEAPON::_IS_WEAPON_MOD_ON_WEAPON_OBJECT","h,u32->b",obj,id)
end
local function remove(id)
call("WEAPON::_REMOVE_WEAPON_OBJECT_COMPONENT","h,u32->b",obj,id)
return present(id)==false
end
local before=present(part.silencer)
if before==true then return false end
if before~=false then return false end
local stock=part.stock and present(part.stock)
if part.stock and type(stock)~="boolean" then return false end
if stock and not remove(part.stock)then
if present(part.stock)~=true then component(call,obj,part.stock)end
return false
end
component(call,obj,part.silencer)
if present(part.silencer)==true
and call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED","h->b",a.h)==true then return true end
if present(part.silencer)~=false then remove(part.silencer)end
if stock and present(part.stock)~=true then
component(call,obj,part.stock)
if present(part.stock)~=true then return false,"Factory muzzle could not be confirmed." end
end
return false
end
return function(M,S,C)
function M.suppressorQuote(w,p)
local current,site=M.find(w,p.uid)
local item=M.upgrades.issued(w,M,p)
local part=parts[item.hash]
local selected=fitted(p,part)
local cost=if not part or has(p,part)then 0 else 250
local balance=w.families[C.player].funds
local why=if current~=p or site~=0 or p.fallen or(S.guard and S.guard.active(p.uid)==p.uid)
or(S.runs and S.runs.busy(w,p.uid))then "Choose an off-duty reserve."
elseif not part then "Select an AZ1200, VF5 or Duke 556 first."
elseif cost>balance then "Not enough crew reserves." else nil
local label=if selected then "Remove suppressor" elseif cost>0 then "Buy suppressor" else "Fit suppressor"
return{price=cost,label=label,selected=selected,weapon=item.label,why=why,
key=table.concat({p.uid,item.hash or 0,mask(p.silencers),mask(p.silenced),balance},",")}
end
function M.suppressor(w,p,key,save)
local q=M.suppressorQuote(w,p)
if q.why then return false,q.why end
if key~=q.key then return false,"Kit or reserves changed. Review the price." end
local part=parts[M.upgrades.issued(w,M,p).hash]
local owned,installed=p.silencers,p.silenced
local function change()
p.silencers=bit32.bor(mask(owned),part.bit)
p.silenced=bit32.bxor(bit32.band(mask(installed),mask(owned)),part.bit)
end
local function undo()p.silencers,p.silenced=owned,installed end
if q.price~=0 then
local ok,msg=M.upgrades.spend(w,S,C,nil,q.price,"Suppressor",save,change,undo)
if not ok then return false,msg end
else
change()
local ok,saved=pcall(save,true)
if not ok or not saved then undo()return false,"Could not save. No change made." end
end
return true,if q.selected then "Suppressor stored." else "Suppressor ready for the next call."
end
function M.muffle(w,a,call,exists,dead,notify)
local p=a.identity
if a.borrowed or a.playerHarm or not p or not p.silenced or p.silenced==0 or a.needsAid or a.prone or a.missing
or a.aidCheck or a.supply or w.t<(a.fitAt or 0)then return end
a.fitAt=w.t+1
if S.hostile and S.hostile(p.uid)then return end
local hash=M.upgrades.issued(w,M,p).hash
local part=parts[hash]
if not fitted(p,part)or not exists(a.h)or dead(a.h)~=false or not a.model
or call("PED::IS_PED_A_PLAYER","h->b",a.h)~=false then return end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",a.h)
if type(model)~="string" or model:upper()~=a.model:upper()then return end
local buf=a.weaponRead or buffer.create(4)
a.weaponRead=buf
buffer.writeu32(buf,0,0)
if call("WEAPON::GET_CURRENT_PED_WEAPON","h,buf,i32,b->b",a.h,buf,0,false)~=true
or buffer.readu32(buf,0)~=hash then return end
if call("WEAPON::_IS_PED_CURRENT_WEAPON_SILENCED","h->b",a.h)~=false then return end
local obj=call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX","h,i32->h",a.h,0)
if not exists(obj)or obj==a.h or a.failedObject==obj then return end
local ok,why=fit(a,call,part,obj)
if not ok then
a.failedObject=obj
if not a.fitWarn then
a.fitWarn=true
notify("Bodyguard",why or "Suppressor unavailable on this weapon. It stays in their kit.")
end
end
end
end
end)()

local Species=(function()
return{
["0XE5AC21F019D0FEAB"]="Frog",["0X238089A714D7AC04"]="Frog",["0X8EBF18A914C983AF"]="Frog",["0X1D114E22446C969D"]="Toad",["0X368842D42E48262F"]="Toad",["0X7FAA4948BF9821A5"]="Mockingbird",["0X134769313A7D4BB8"]="Crab",["0XE90F78054BF7F874"]="Crab",["0X7F9C9A53448B095E"]="Barracuda",["0X763AEC56FEF02612"]="Bass",["0X394D5729078711DB"]="Bass",["0X31A72D634EE06CFC"]="Bass",["0X7EFE132328B8A025"]="Bluegill",["0X7EB1764F767D6DB6"]="Carp",["0X7DB8AF74BA896E37"]="Catfish",["0XF2ECFE4F3DADC788"]="Chubsucker",["0X14DD6EE78894DBED"]="Cobia",["0XF91F69A1FA7E3482"]="Damselfish",["0X7443A70527844EB4"]="Dolphinfish",["0X590C4FEC573771A1"]="Drum",["0XA6DA38950FE0CD06"]="Eel",["0X3483B991545EB8C3"]="Eel",["0XE07715A62483A78F"]="Eel",["0X9C2151090FF80B2A"]="Fish",["0X0B135E2D42816BCB"]="Fish",["0X0D8BB09A64DBF5F9"]="Frankenfish",["0XB6E532E2CA5A44DB"]="Gar",["0X6BF3296CA050F086"]="Grouper",["0X5BA85D8A8C5DF8FF"]="Grouper",["0XB6A3DAC55A48CBAF"]="Grouper",["0X20A01E0A3DFB74DF"]="Grunt",["0XD2EB9FFBE65A59E4"]="Herring",["0XF9E6D0D00315F95F"]="Hogfish",["0X5768F373FBEB1D09"]="Jack",["0X6F4CD19325065B7F"]="Jellyfish",["0X43593B465A4CAEE5"]="Lionfish",["0XC70D3751ADB2F360"]="Mackerel",["0X55583DCC6F7F4F4D"]="Parrotfish",["0X8D8BB9C60CC63D76"]="Permit",["0X04739EA95782A9C9"]="Pickeral",["0X4B600D7CC43F914B"]="Porgy",["0X69013EA33CA9D767"]="Ray",["0X04018E13211264C8"]="Sailfish",["0X3C01CDE11F3550CE"]="Shark",["0X849096680F879F41"]="Shark",["0X617DEE7EADF9B4E4"]="Shark",["0X4014084A72F4F532"]="Shark",["0XCBA36F16F60127AB"]="Shark",["0X150551C453EA7AF1"]="Snapper",["0X16F688DD327AB1AF"]="Snapper",["0X8B19306E7F81E808"]="Snook",["0XC141C11066A12B8F"]="Spadefish",["0X16D9C21E0562FBFB"]="Stingray",["0XA7CF530F0F0C474F"]="Sunfish",["0XA81503572F836490"]="Swordfish",["0X00A7CA802D95CF65"]="Tarpon",["0X60484B4C8192A3B9"]="Tuna",["0XE3B9AC6FEE19E020"]="Tuna",["0XB2C77AE94D15791C"]="Armadillo",["0X8CC3B15E89B87F37"]="Bat",["0X9FAFF57301B2D64B"]="Cattle",["0X7B9AE43FD3812ABC"]="Cattle",["0X0579851101E049D1"]="Deer",["0XF66D786383A564C6"]="Deer",["0X75A05266990C8F4B"]="Deer",["0X696AD784718503C1"]="Dog",["0XDD858E36C43748F1"]="Dog",["0XED4418E4994E2A59"]="Dog",["0X69B3CE595C36A94F"]="Dog",["0X757D29DD008C9A10"]="Dog",["0X530119CE2C8C2C7B"]="Dog",["0XF214BEDDCCA5D317"]="Dog",["0XF3928FEB8B3A9E6A"]="Dog",["0X9358E3A84ADD3C63"]="Dog",["0X0D218D6D1BC9A48E"]="Dog",["0X72FA12A8666EFEF6"]="Dog",["0X90672F82474E460F"]="Dog",["0X3B7318464FD78059"]="Dog",["0X3CD15BC7AE86F886"]="Dog",["0XCBA22053E601503A"]="Dog",["0X1CFE14F55D98CE23"]="Dog",["0X21C22A21438D2714"]="Dog",["0X93E7B25792C942F7"]="Dog",["0XB232025905F80B59"]="Dolphin",["0X41DB242711A2662C"]="Manatee",["0XB583B1BEC277B731"]="Manatee",["0X785067786233950A"]="Squirrel",["0X32AB66A590F10B28"]="Whale",["0XDD7F9E77506B9B78"]="Whale",["0XCC163C23E5B4C53A"]="Alligator",["0X3B07B997653A57C7"]="Alligator",["0X16CE78044EED2B21"]="Alligator",["0X60B6B703517AE350"]="Caiman",["0X4F1EA219DAA1FD01"]="Crocodile",["0XB6F798137791350D"]="Crocodile",["0X886820B8B82C3E9E"]="Crocodile",["0X15E27C8DD4E7B55B"]="Crocodile",["0X261B04D6FAF12141"]="Crocodile",["0X6C1530B04FACC889"]="Iguana",["0X09DF2A8FEA549FC7"]="Monitor",["0X2B85548FF876EBAC"]="Snake",["0X00B008B15630F9F8"]="Snake",["0X89123293AF13E8B0"]="Snake",["0XF5D268E5D381D898"]="Snake",["0XA2EEE55DE09E0892"]="Snake",["0XDA416CD962204047"]="Snake",["0X4543FAFF6B46C0C7"]="Tortoise",["0XD9FAD6DC1C50C60C"]="Tortoise",["0X397755239C9BED8E"]="Turtle",["0X2FF03F5EA4157F80"]="Turtle",["0X5B60C3986164BFBB"]="Turtle",["0XE822A22C68E824A8"]="Frog",["0X6F870D43337CE0B5"]="Frog",["0X20637CADD3E166C4"]="Anhinga",["0XC0ED404234110767"]="Bird",["0XCB7E79FB88843E3B"]="Caracara",["0X79B88D477D9BB0D3"]="Cardinal",["0XF4023397EF3B54C1"]="Chickadee",["0X389F3B73FB0A0D87"]="Chicken",["0X502A0DAC6F986643"]="Chicken",["0XD4B6BD5542F359A2"]="Chicken",["0X3851359D5123190C"]="Chicken",["0X8E247A08E7E47EFC"]="Cockatoo",["0XCF12CC90403B0EC9"]="Cormorant",["0X23FB60934E938F92"]="Crane",["0X1EB9238F686A8FFC"]="Crow",["0XB63445F9AC41BF1A"]="Dodo",["0XF57BB1C97ED148F6"]="Dodo",["0X2DA2039A58ECB543"]="Dodo",["0X13ABF047DDA07FBD"]="Duck",["0XC8075BDF1823F37E"]="Duck",["0XF85DA27F7CF047AE"]="Duck",["0X269141C438965D23"]="Duck",["0X417BD40508A721A1"]="Eagle",["0X30DC2BA6D8C7D817"]="Eagle",["0X440C3D008AEB6DAF"]="Eagle",["0XD0EC2CA8803C2C63"]="Eagle",["0X03BB33360683F90B"]="Eagle",["0X66AF9CE05E7DB99C"]="Egret",["0X47848F158B3BCBB2"]="Falcon",["0X50781DF9655BC276"]="Finch",["0X6380BA3264E90DFF"]="Finch",["0XF54FE917BD4C3602"]="Flamingo",["0XC5B27CA43A97C6F4"]="Frigatebird",["0XA89CE0D2D897711A"]="Gallinule",["0X794B7CF4C221BC3C"]="Gannet",["0X19C29F14560B5178"]="Goose",["0XF531FC253EC0DCAA"]="Gull",["0X2804EC5DF4CCB358"]="Gull",["0X36AFAD903A6373FB"]="Gull",["0X1B875A15A0B28457"]="Hawk",["0X2921491F2AC19A7B"]="Hawk",["0XEC7925849ED0145C"]="Heron",["0X47A5CCE1B8B37FBF"]="Heron",["0X654A68ABE90DC342"]="Heron",["0XC9F1FF591AA8C2E2"]="Ibis",["0XB778A297C781F9F8"]="Ibis",["0X756FFE347C563523"]="Jay",["0XA069DB761A405E2F"]="Jay",["0X0972600D7E9EA1EC"]="Killdeer",["0X94C42965DC9945D4"]="Loon",["0XBA83FD7BCC9015C9"]="Oriole",["0X0C667DA1D98DF38F"]="Oriole",["0XC4E07D71B2C0169C"]="Oriole",["0X1C0F8062993A5CE7"]="Osprey",["0X06AE53F9F9416B58"]="Owl",["0X428AC324A19BFBBA"]="Owl",["0X698E5BAC8D94EA77"]="Parakeet",["0X86D61B446B73A0F8"]="Parrot",["0XE6BB03754CFEC831"]="Parrot",["0XEFF1C667AF06119D"]="Parrot",["0X0AA3E2E476FA97F0"]="Dove",["0X5346443AEC578397"]="Peafowl",["0XD955E0D015E02B62"]="Pelican",["0XFF5E4870D8D101D6"]="Pelican",["0XBA88840521297B20"]="Pelican",["0XC938B3B02E22482C"]="Pigeon",["0X4AA229ACA02A13CB"]="Robin",["0X147405EB1BD01145"]="Sanderling",["0XCCE78F4460AAE5DE"]="Sandpiper",["0X984A14C449F3CDB2"]="Sparrow",["0XD5A1FD9B84AE619A"]="Spoonbill",["0XF0BB751A736358B5"]="Stork",["0XFF86739986095A63"]="Swan",["0X2F357042A15FAD2D"]="Tern",["0XB8D81A56022438CD"]="TurkeyHen",["0XA13F54B1AF590A18"]="Turkey",["0X5A35DA930DAC25E3"]="Vulture",["0XBFD0011105057E26"]="Vulture",["0X46BD640CDD63D62D"]="Woodpecker",["0X0A7F85B3E3323FAE"]="Woodpecker",["0X3CB90BFC619E954A"]="Crab",["0X1BB77C8D529BAC74"]="Crab",["0XFA07F410237F860F"]="Crawfish",["0X8DF822EE92F4A98E"]="Lobster",["0X4299AEC38CEBAA55"]="Shark",["0XAC1AD04D7334E54B"]="Jellyfish",["0X1B4E9270B06A2E6B"]="Porgy",["0X3BC04F18C668BC47"]="Ray",["0X44C11C94F8351E3F"]="Ray",["0X7A97E18CDE705A15"]="Tarantula",["0XB2B38E40FE17F532"]="Fly",["0X77DC3510037DCE9B"]="Bear",["0X0A96439A006436D6"]="Bear",["0X2FFE1F58C74E6F91"]="Bear",["0XA10C2CC40A899475"]="Bear",["0X7A838884E2AD865C"]="Boar",["0X2110B54523C9864C"]="Boar",["0X63CD79FA8E9A2350"]="Boar",["0XD6E4129A62C09770"]="Boar",["0XFC68E808B510F820"]="Bobcat",["0X7921A5A962E0157A"]="Bobcat",["0X4E96EEC008E84A97"]="Cat",["0X9F0F8BC9AA7474B5"]="Cat",["0XE69175F200B551C1"]="Cat",["0XBDD54D10ADBAC9D8"]="Cattle",["0X3FEAC7E484A76A55"]="Cattle",["0X0EC43010C3A27EED"]="Chimpanzee",["0X813496669306689D"]="Chimpanzee",["0XE8F0840C0C341E94"]="Chimpanzee",["0X9F7EE14A86CE7875"]="Chimpanzee",["0X5BDB951FD578A409"]="Coyote",["0XDF44DF5198CAF527"]="Coyote",["0X37DCBB4393B34BD3"]="Deer",["0X7F18A6F247C3BD14"]="Deer",["0X46D06C3AFD2299E8"]="Deer",["0X7527005B005C813E"]="Deer",["0X9957513219147E9C"]="Dog",["0X524F727E17D9E3DA"]="Dog",["0XC968E5447A26CB76"]="Dog",["0XBF0968D0E726B44C"]="Dog",["0XF32D888726E0B25E"]="Dog",["0X567E5686EE64E605"]="Dog",["0XA90728165725A86D"]="Dog",["0X1FC105F712AC5FFE"]="Dog",["0X4CEF56F74A60D46A"]="Dog",["0XD0D9D90B4952D157"]="Dog",["0X4FE7CCDEF490A242"]="Dog",["0XDBBA7C3D07B76953"]="Dog",["0X3F6AC9CC05284F83"]="Dog",["0X5FA031C389DF74AD"]="Dog",["0XEEB14C64725932D6"]="Dog",["0X28AA5A0B4023564A"]="Dog",["0XEB46F3055CFCD3B6"]="Dog",["0XA09E694941B76EC4"]="Dog",["0X86F582C846A9860E"]="Dog",["0XAC8542F2AC438A96"]="Dog",["0XC9B1F3598F911CB1"]="Dog",["0XD067B5F0EDEAFCCF"]="Dog",["0X7B17DF6E9F694C8F"]="Dog",["0XA4042CEBCB47589E"]="Dog",["0XE502DFE97EC6494E"]="Dog",["0X8948195E4814E12E"]="Dog",["0XA4BC403328D25299"]="Dog",["0X0CC7B05FA9DF60DF"]="Dog",["0XAB0489377890EA63"]="Dolphin",["0X540996C4036DDA07"]="Fox",["0X45B215F3E2E37C29"]="Fox",["0XC225F547AA7BB0CB"]="Fox",["0X4E7DBE50742DC605"]="Fox",["0X124BF883A1E481BB"]="Fox",["0XCAFD90900985BFF8"]="Goat",["0X00DA84A590E30D7C"]="Goat",["0X1F9F0353C3D4A451"]="Goat",["0X3221ACA0CDC1F58D"]="Horse",["0X8E6929B2E73E3F2C"]="Horse",["0XD408A41533BD716D"]="Horse",["0X2B36F9213FE774F5"]="Macaque",["0XC24CB5299FDF7046"]="Monkey",["0X3043EB5B92788CE1"]="Mouse",["0X96C46FF5B2DF4D34"]="Muskrat",["0X7F0C451F063187D9"]="Nutria",["0X0C5D1D77DB4D674B"]="Opossum",["0X8C685EA75A1C78D2"]="Opossum",["0XCE236E48E657B076"]="Otter",["0XC6E7E49266B1EE9F"]="Panther",["0X03609D1A43FB5AA9"]="Panther",["0X26417F50D0746FE7"]="Panther",["0XE33C86AE4646CB4E"]="Panther",["0X492FE28995737A67"]="Panther",["0X1BBCE74E70DFE583"]="Pig",["0X11407CE84A6C4684"]="Rabbit",["0X006B6DFC5EEB3E19"]="Rabbit",["0XE63EE319C8A9EFB1"]="Raccoon",["0XFB70E5F41A8EB361"]="Raccoon",["0XAF03E34B3CAEFB2A"]="Rat",["0XA935F87073B6349B"]="Sheep",["0X7D7C7A5D05A3AF5C"]="Sheep",["0XD4895EB93B0B210D"]="Skunk",["0XE7F7F58DC54686D9"]="Tiger",["0XEDAC520B2013A1B1"]="Whale",["0X872D5C206126BD0D"]="Whale",["0X070D9F2B5087B7DD"]="Whale",["0X1F1EF3358EC2F4BC"]="Whale",["0XD824844D21A18524"]="Alligator",["0X2BAC3FDB15AB81A9"]="Alligator",["0XF5AFAB9D3DC3D199"]="Iguana",["0X6DE86F7C80E4767B"]="Iguana",["0X8F3CE1C977482FDA"]="Iguana",["0X59ABAFB7C55375A6"]="Iguana",["0X3899C402EF91761F"]="Snake",["0X80CA317ECF58197A"]="Snake",["0X80EEF5A7F4B0D9A7"]="Turtle",-- crr_turtle_seagreen_m_00  -- vise-validate: model-hash
}
end)()

local CrewPanel=(function()
local tabs={"Recruit","Roster","Assignments","Name","Funds","Style"}
local red,amber={1,.41,.38},{1,.77,.32}
local function signed(n,cash)
return(if n<0 then "-" elseif n>0 then "+" else "")..(if cash then "$" else "")..math.abs(n)
end
local function dollars(n)
return(if n<0 then "-$" else "$")..math.abs(n)
end
return function(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs,locator,funds,emblems,image)
local sm,base,bold=face(23),face(26),face(31,2)
local pen,brush,large=face(27,3),face(31,3),face(44,3)
local function tag(s,x,y,w,c,f,align)
if not s then return end
if width(s,f)>w then f=brush end
if width(s,f)>w then f=bold end
if width(s,f)>w then f=face(26,2)end
if width(s,f)>w then f=face(23,2)end
label(s,x,y,w,c,f,align)
end
local function paint(x,y,w,c)
if not image or not image("swipe",x,y,w,13,.96,c)then line(x,y+11,x+w,y+4,c,5)end
dot(x-6,y+9,4,c)
dot(x-13,y+5,2,c)
line(x+w*.76,y+12,x+w+9,y+5,c,2)
dot(x+w+15,y+4,2.8,c)
end
local function turn(x,y,d)
line(x,y-13,x+17*d,y-2,pink,6)
line(x+17*d,y-2,x-d*3,y+12,pink,4)
dot(x-4*d,y+15,2.6,pink)
end
local function crest(art,x,y,r,tint)
if not art or not tint or not emblems then return end
if image then image("burst",x-r*1.88,y-r*1.58,r*3.76,r*3.16,.48,tint)end
dot(x,y,r+6,night)
emblems.preview(art,x,y,r,tint,rect,dot,line)
end
local function field(y,key,value,c)
if not value or value=="" then return end
label(key,740,y,219,lilac,if width(key,base)>219 then face(26,2)else base)
label(value,966,y-4,423,c or white,if width(value,bold)>423 then face(23,2)else bold,1)
end
local function note(s,y,c)
if s and s~="" then paragraph(s,740,y,650,c or lilac,if width(s,base)>1790 then sm else base,31,3)end
end
local function result()
if a.msg then paragraph(a.msg,740,678,650,if a.good then mint elseif a.confirm then white else amber,base,31,3)end
end
local function balance(n)
return if n<0 then red elseif n>0 then mint else white
end

if not a.manage and not a.posting and not(a.cash and a.cash.picking)then
for i,name in ipairs(tabs)do
local x=46+(i-1)*226
local active=i==(a.cursor or a.tab)
tag(name,x,84,218,if active then pink else lilac,face(29,2))
if active then paint(x,123,math.min(198,width(name,face(29,2))+8),pink)end
end
end
if a.cash then return funds.draw(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs,image)end
if a.tab==4 or a.n==0 then
crest(a.crest,335,387,106,a.tint)
tag(a.name,54,567,562,a.tint or mint,large,.5)
if a.tab==4 then label("Current name",57,631,558,muted,pen,.5)end
if a.operation then label(a.manage,740,161,650,lilac,bold)end
tag(a.title,739,230,650,white,large)
paint(740,283,math.clamp(width(a.title,large),145,590),pink)
note(a.hint,328)
if a.budget then
local b=a.budget
field(457,"Income",dollars(b.gross).." per cycle",mint)
field(514,"Signing fee",dollars(b.signing))
field(570,"Wages",dollars(b.wage).." per cycle")
if b.fees>0 then field(626,"Signing fees due",dollars(b.fees),amber)end
end
result()
return
end

local selected=a.at-(a.first or 1)+1
local r=a.rows[selected]
if a.manage or a.posting then tag(a.manage or a.title,62,112,586,white,face(31,2))end
for i,item in ipairs(a.rows)do
local y=176+63*(i-1)
if i==selected then
line(37,y+4,51,y+16,pink,4)line(51,y+16,37,y+28,pink,4)
end
tag(item.label,68,y,if a.style then 263 else 585,if i==selected then pink else white,face(if i==selected then 32 else 27,2))
if a.style then tag(item.choice,347,y,300,if i==selected then a.style.tint else muted,face(26,2),1)end
end
if a.n>1 then label(a.at.." / "..a.n,65,757,273,muted,face(23,2))end

if a.style then
local s=a.style
crest(s.art,1058,285,91,s.tint)
turn(784,490,-1)
turn(1327,490,1)
tag(r.choice,820,459,474,s.tint,large,.5)
label(r.at.." / "..r.total,876,519,362,lilac,pen,.5)
if r.changed then label("Preview only. Apply to save.",60,556,581,white,base,.5)end
if s.quote then
local q=s.quote
label(q.count.." hires    /    "..q.buy.." new purchases",740,563,650,white,base,.5)
field(611,"Total cost",dollars(q.price).." / "..dollars(s.balance),if q.price>s.balance then red else mint)
if not a.msg then note(q.why or "Only missing weapons cost money. Stored kits remain available in Roster.",677,if q.why then amber else lilac)end
else
local hint=if a.at==1 then "See your colors on crew labels."
elseif a.at==2 then "Home and bodyguards keep their own symbols."
elseif a.at==3 then "Changes the models used for new guards and reinforcements. Existing people change on their next visit."
else "Personal choices in Roster take priority. A new model can change a face as well as clothing."
if not a.msg then note(hint,589)end
end
result()
return
end

if a.posting or a.manage then
if r.position then
label(r.tag,79,639,542,if r.tag=="Under raid" then red else lilac,base,.5)
elseif not a.foreman then
if r.note then
local f=if r.note:find("Left / Right",1,true)==1 then pen else base
label(r.note,58,639,586,white,f,.5)
end
if r.tag then label(r.tag,77,684,549,lilac,sm,.5)end
end
elseif a.after then
label(a.source,57,639,586,lilac,base,.5)
elseif not a.foreman then
local role=if a.localSite then "Foreman" elseif a.deployed then "Bodyguard" elseif a.managing then "Manager" else "Reserve"
label(role,63,639,577,white,bold,.5)
if a.managing or a.deployed then label(r.note,62,684,576,lilac,sm,.5)end
end

local c=a.compare
if c then
local b,p=c.before,c.after
local function post(y,caption,d,color)
label(caption,740,y,159,muted,sm)
tag(d.name,898,y-6,490,color,brush,1)
if d.trait then
label(d.trait..(if d.trust then "   /   Trust "..d.trust.." of 5" else ""),868,y+36,521,lilac,sm,1)
end
end
post(173,"Current",b,lilac)
post(271,"Proposed",p,white)
local function delta(y,key,from,to,cash)
local function format(n)return if cash then dollars(n)else signed(n)end
label(key,740,y,191,lilac,base)
label(format(from),926,y,116,muted,base,1)
line(1069,y+8,1080,y+13,lilac,3)
line(1080,y+13,1068,y+20,lilac,3)
label(format(to),1062,y-4,155,white,bold,1)
label(if from==to then "Even" else signed(to-from,cash),1223,y-4,165,balance(to-from),bold,1)
end
delta(402,"Per cycle",b.income,p.income,true)
if c.protected then field(463,"Defense","Protected",mint)
else delta(463,"Defense",b.defense,p.defense)end
note(c.note,533,white)
if c.from then
label(c.from,740,601,647,lilac,bold)
label(signed(c.money,true).." per cycle    "..(if c.points then signed(c.points).." defense" else "Protected"),740,640,649,muted,sm)
end
elseif a.localSite then
tag(a.localSite,740,215,649,white,brush)
field(306,"Trait",a.trait or "Unknown")
field(370,"Defense",signed(a.defense).." points")
label("No wages or crew slot",740,447,642,mint,bold)
note("This foreman stays at the operation. Assign a hired manager to take over and earn Trust.",532)
elseif a.foreman then
local project=locator(1054,132,342,304,.75)
for _,id in ipairs(a.owned)do
if id==a.site then continue end
local x,y=project(a.sites[id])
dot(x,y,4.2,night)dot(x,y,3.1,mint)
end
local x,y=project(a.sites[a.site])
dot(x,y,10,night)dot(x,y,8.5,white)dot(x,y,6,pink)
tag(a.status,740,197,305,if a.status=="Under raid" then red else mint,brush)
label(a.distance and a.distance.." away",740,253,300,lilac,base)
label(dollars(a.income).." per 10 min",740,313,304,white,bold)
field(448,a.position,if a.position=="Vacant" then "No one assigned" else a.foreman)
local detail=(a.managerTrait or "")..(if a.managerTrust then "   /   Trust "..a.managerTrust.." of 5" else "")
field(496,"Defense",if a.held then "Protected" else signed(a.defense).." points",mint)
if detail~="" then label(detail,740,537,648,lilac,sm,1)end
field(581,"Home",a.home or "Not set")
local lock=if a.wait then "Can move in "..a.wait elseif a.held then "Safe from raids. Managers build Trust twice as fast."
else a.block or(if a.manage then "Moving Home shifts protection and locks it for 24 in-game hours." else nil)
if lock and not a.msg then note(lock,645,if a.wait or a.block then amber else lilac)end
elseif a.after then
local b,f=a.budget,a.after
tag(a.trait,740,143,649,white,brush)
label("Trust "..a.trust.." of 5",740,193,641,lilac,sm)
field(259,"As manager",signed(a.income,true).." per cycle    "..signed(a.defense).." defense",mint)
field(318,"As bodyguard",a.perk)
field(415,"Signing fee",dollars(b.signing))
field(472,"Wages",dollars(b.wage).." per cycle")
field(531,"With hire",dollars(f.net).." per cycle")
field(589,"First cycle after fees",dollars(f.next),balance(f.next))
if not a.msg then note(a.hint,663)end
elseif a.trust then
tag(a.trait,740,156,644,white,brush)
local progress=if a.trust==5 then "Maximum" elseif a.guardChoice or a.deployed then "+1 per job nearby"
elseif not a.managing then "Duty or contracts" else "Next in "..a.cycles..(if a.cycles==1 then " cycle" else " cycles")
label("Trust "..a.trust.." of 5    /    "..progress,740,212,644,lilac,sm)
field(292,"Guard perk",a.perk)
if a.guardChoice then
field(354,"Health",a.health.."x normal",mint)
field(416,"Accuracy",(a.aim or 60).." / 100")
elseif a.budget then
local b=a.budget
local value=(if a.managing then a.income else 0)-b.wage
field(354,"Net contribution",signed(value,true).." per cycle",balance(value))
field(416,"Crew income",dollars(b.net).." per cycle",balance(b.net))
field(471,"Wages",dollars(b.wages).." per cycle")
if b.fees>0 then label("Fees due    "..dollars(b.fees),97,720,510,amber,sm,.5)end
else
field(354,"Manager",signed(a.income,true).." per cycle    "..signed(a.defense).." defense")
end
note(a.hint,537)
end
result()
end
end)()

local GivenNames=(function()
return{
Guardia={
"Adriana Ana Beatriz Caridad Carmen Celia Clara Consuelo Daisy Dalia Dulce Elena Emilia Estela Eva Gloria Graciela Haydée Ileana Inés Isabel Ivette Josefina Lidia Lourdes Lucía Luisa Maribel Maritza Marlen Marta Mercedes Milagros Miriam Natalia Niurka Olga Raquel Rosa Valeria Xiomara",
"Alberto Alexis Armando Arturo Camilo César Darío Eduardo Ernesto Esteban Federico Francisco Gustavo Humberto Jorge José-Luis Leonardo Lorenzo Luis Manuel Miguel Nelson Pablo Pedro Rafael Ramón Reinaldo Tomás Yordan",
"Acosta Aguilera Alonso Álvarez Batista Benítez Cabrera Calvo Cárdenas Carrasco Cedeño Céspedes Chacón Collazo Cortés Cuesta Díaz Domínguez Duarte Espinosa Fajardo Fernández Ferrer Fuentes García Gómez González Guerra Gutiérrez Hernández Iglesias Jiménez León Lima López Machado Márquez Méndez Montes Navarro Núñez Padrón Pérez Prieto Rodríguez Romero Sánchez Santana Valdés",
},
S4S={
"Adeline Agnès Altagrâce Anaïse Anne-Marie Carline Cassandra Claudette Darline Daphnée Déborah Éliane Emmanuella Esther Fabienne Farah Fabiola Florence Gaëlle Guerline Jacqueline Johanne Judith Ketsia Laure Lovely Lucienne Magalie Manoucheka Marie-Claire Micheline Mireille Nadège Nathalie Pascale Roseline Ruth Sabine Solange Tamara Vanessa",
"Alain Amos Anderson Richard Dimitri Davidson Dieudonné Eddy Éric Émilien Enock Ernst Kenny Evans Gérard Georges Gérald Jackson Jameson Jean-Marc Jonas Josué Kensley Luc Lucien Marc Mathias Ronald Serge",
"Abraham Alcide Alphonse Ambroise Anglade Armand Aubert Auguste Benoît Bernard Bertrand Bien-Aimé Blaise Boisvert Brice Cadet Charlier Clément Constant Damas Daniel Délice Desrosiers Dieujuste Dorval Dupré Duval Elie Exantus Faustin Félix Fortuné Gabriel Germain Guerrier Henry Hilaire Honoré Joseph-Louis Laguerre Laroche Léger Mathurin Nicolas Olivier Potin Saint-Fleur Saint-Louis Vincent",
},
PTT={
"Aaliyah Alexis Alicia Alisha Amara Amber Angela Anita April Brianna Candace Carmen Cierra Dana Danielle Ebony Erica Faith Gabrielle Imani Jade Janelle Jasmine Joy Kiara Latoya Leah Lisa Monique Nia Nicole Patrice Renee Rochelle Simone Talia Tamika Tasha Tiffany Valerie Whitney",
"Andre Anthony Brandon Cameron Curtis Damon Desmond Devin Donovan Quentin Eric Everett Jamal Jason Jordan Kendrick Kenneth Khalil Leon Marcus Marquise Miles Nathan Omar Quincy Russell Shawn Stefan Xavier",
"Adams Allen Anderson Austin Bailey Bell Bennett Bishop Boyd Bradley Butler Campbell Carter Clark Coleman Collins Cook Crawford Daniels Dixon Douglas Edwards Evans Fields Fisher Freeman Green Hall Harris Henderson Hill Howard Jackson Johnson Lewis Martin Mitchell Moore Morris Nelson Powell Richardson Scott Simmons Smith Thomas Walker Washington Wright",
},
M7={
"Abigail Alba Alejandra Alicia Alma Amanda Andrea Araceli Beatriz Brenda Cecilia Claudia Concepción Diana Doris Elena Eliana Esmeralda Estefanía Evelyn Fátima Flor Gabriela Guadalupe Irma Jacqueline Karla Laura Leticia Lorena Marisol María Nancy Noemí Patricia Reina Rocío Sandra Silvia Verónica Wendy",
"Abel Alfredo Alexander Alonso Antonio Armando Ariel Bryan César Darwin Dennis Douglas Edwin Elmer Ernesto Francisco Gerardo Guillermo Henry Hugo José Juan Mauricio Nelson Omar René Salvador Sergio Walter",
"Aguilar Alvarado Amaya Aquino Arévalo Ávila Ayala Ávalos Barahona Benítez Bonilla Cáceres Canales Carballo Castellanos Cea Cerén Chicas Claros Cortez Domínguez Dubón Escobar Espinoza Galdámez Granados Hernández Iraheta Lara Lemus López Martínez Mejía Menjívar Miranda Montoya Morán Orellana Palacios Pérez Portillo Quintanilla Ramírez Rivas Rodríguez Sánchez Vásquez Ventura Zelaya",
},
Polilla={
"Adela Adriana Alejandra Amparo Ángela Antonia Aura Camila Carolina Catalina Clara Cristina Daniela Diana Fernanda Gloria Isabel Juliana Laura Lina Lorena Lucía Luz Marcela Mariana Marina Marleny Martha Mónica Natalia Paola Paula Pilar Rocío Sara Sofía Tatiana Teresa Valentina Violeta Viviana",
"Alejandro Álvaro Andrés-Felipe Antonio Camilo César Diego Emilio Esteban Felipe Fernando Gabriel Germán Gonzalo Hernán Jaime Jorge Juan Julián Leonardo Mauricio Miguel Pablo Pedro Ricardo Santiago Sergio Simón Wilson",
"Acosta Álvarez Arango Arias Becerra Beltrán Bernal Botero Calderón Cárdenas Cardona Carmona Carvajal Castaño Castro Córdoba Correa Cortés Cuéllar Delgado Escobar Espitia García Gaviria Giraldo González Gómez Gutiérrez Hernández Jaramillo Londoño López Marín Martínez Medina Mendoza Montoya Moreno Muñoz Ocampo Ospina Pardo Ramírez Restrepo Ríos Rodríguez Salazar Vargas Zapata",
},
General={
"Abby Aisha Alexia Alice Alicia Alison Amelia Amira Angela Anika April Audrey Avery Beth Bianca Brooke Cara Carla Carmen Casey Celeste Charlotte Chelsea Chloe Christina Claire Cora Dana Daria Dawn Debra Eleanor Elena Emma Eva Evelyn Fatima Fiona Gina Grace Hailey Hannah Irene Iris Isabel Jade Janet Jasmine Jessica June Karen Kayla Laura Lauren Leah Leila Linh Lisa Lucy Luna Maria Marisol Maya Mei Melanie Melissa Mia Michelle Naomi Nina Nora Olivia Paige Paula Priya Quinn Rachel Renee Rina Rose Ruth Sandra Sarah Sasha Serena Simone Sofia Stella Susan Tara Tessa Valeria Victoria Vivian Yvonne Zoe",
"Aaron Adam Adrian Alberto Allen Amir Andrew Anthony Antonio Arjun Arturo Axel Benjamin Bernard Billy Brad Brett Carlos Charles Charlie Chris Christopher Cody Colin Daniel David Derek Devin Diego Dominic Don Dustin Eduardo Elias Elliot Eric Ethan Evan Ezra Felix Fernando Finn Frank Gabriel Garrett Gary George Gordon Hector Henry Hugh Ian Isaiah Jack Jacob James Javier John Jonathan Jose Julian Justin Keith Kenji Kevin Kyle Leon Liam Luis Luke Manuel Mark Martin Mateo Matt Michael Miguel Miles Minh Nathan Nicholas Noah Oliver Patrick Paul Peter Phillip Rafael Raul Ravi Reza Richard Robert Ryan Samuel Sebastian Shawn Simon Stephen Steven Tariq Tim Todd Trent Trey Vincent Wesley William Zach",
"Adams Ahmed Alvarez Anderson Archer Bailey Baker Becker Bell Bennett Bishop Blake Brooks Brown Burton Byrne Campbell Carr Carter Chang Chavez Choi Clark Cohen Cole Collins Cooper Cruz Daniels Das Davis Dawson Delgado Desai Diaz Douglas Dunn Ellis Evans Fields Fischer Flores Fong Ford Foster Fox Garcia Gomez Gonzalez Gray Green Griffin Hall Halloran Harris Harrison Hernandez Hill Holmes Howard Hu Hughes Ito Jackson James Jimenez Johnson Jones Jordan Kapoor Kelly Khan Kim King Kowalski Kumar Lam Lee Lewis Li Liu Lopez Ma Martinez McCoy Mendoza Miller Mitchell Moore Morales Morgan Murphy Nelson Nguyen Okafor Ortiz Osei Owens Palmer Parker Perez Price Ramirez Reed Reyes Richardson Riley Rivera Roberts Robinson Rodriguez Rogers Romero Ross Ruiz Russo Sanders Sato Scott Silva Singh Smith Spencer Stewart Tan Taylor Thomas Thompson Torres Turner Valdez Walker Wallace Ward Washington Watson White Williams Wilson Wong Wood Wright Young Zhang",
},
}
end)()

local Guide=(function()
local G={}
local losses={quiet="seen by the target or guards",clean="someone else was hurt",cold="wanted level gained",
fast="over 90 seconds after contact",solo="bodyguard present",study="unseen observation incomplete",identify="target was not identified first"}
function G.summary(j,fee,wait)
local note={}
for _,key in ipairs(j.bonuses)do
if not j.flags[key]or key=="study" and not j.scouted then
table.insert(note,losses[key]or key)
end
end
local reason=if#note>0 then "Lost bonus: "..table.concat(note," / ")else ""
if wait then reason..=(if reason=="" then "" else ". ").."Clean exit pending." end
return "$"..fee.." earned",if reason=="" then "Both bonuses earned." else reason
end
function G.open(vise,version)
local events=vise.events
local reset,isOpen=false,false
local line,key,pending,expires,untilTime,job,inside,away
local g={}
if events and events.on then pcall(events.on,"vise.mods.restore_all",function()reset=true end)end
if vise.exports and vise.exports.provide then
pcall(vise.exports.provide,"perpetuity.status",function()return{version=version,menu_open=isOpen}end)
end
function g.restore()
local value=reset reset=false return value
end
function g.menu(open)
open=not not open
if isOpen==open then return end
isOpen=open
if events and events.emit then pcall(events.emit,"perpetuity:menu",{open=open})end
end
function g.clear()
if line then pcall(vise.native.call,"VISE::_CLEAR_OBJECTIVE","u32->b",line)end
line,key,pending,expires,untilTime=nil,nil,nil,nil,nil
end
function g.step(w,rt)
local j=w.job
if job~=j then job,inside,away=j,false,false end
local h=j and j.hunt
if not h or not rt.x or not rt.y then return end
if not j.active then return "Read the waiting offer in Contracts." end
local r=h.radius or 200
if not h.found then
inside=(rt.x-h.x)^2+(rt.y-h.y)^2<=(r+(if inside then 60 else 0))^2
if not inside then return "Search the area near "..h.label.."." end
return "Identify "..j.name..". Use optics or get a clear look up close."
end
away=(rt.x-(h.lastX or h.x))^2+(rt.y-(h.lastY or h.y))^2>(r+(if away then 60 else 135))^2
if away then return "Return to "..j.name.."'s last known location." end
if j.flags.study and not j.scouted and table.find(j.bonuses,"study")then
return "Optional: watch "..j.name.." unseen for five seconds from 18 to 85 m."
end
local extra={}
for _,k in ipairs(j.bonuses)do
local name=({quiet="stay unseen",fast="finish within 90 seconds",clean="avoid other casualties",cold="avoid wanted stars",solo="go alone"})[k]
if name and j.flags[k]then table.insert(extra,name)end
end
return "Target: "..j.name..(if#extra>0 then ". Bonus: "..table.concat(extra,", ")else ".")
end
function g.tick(w,rt,ui)
if not w.options.guidance or ui.open or ui.talk or not w.job then g.clear()return end
local nextLine=g.step(w,rt)
if not nextLine then g.clear()return end
if key~=nextLine or job~=g.previous then
g.clear()
key,pending,untilTime,g.previous=nextLine,w.t,w.t+30,job
end
if line and w.t>=expires then
pcall(vise.native.call,"VISE::_CLEAR_OBJECTIVE","u32->b",line)
line=nil
end
if not pending or w.t<pending or w.t>=untilTime then return end
local data=buffer.create(#key+1)
buffer.writestring(data,0,key)
local ok,id=pcall(vise.native.call,"VISE::_SHOW_OBJECTIVE","buf,i32->u32",data,10000)
if ok and type(id)=="number" and id>0 then line,expires,pending=id,w.t+10,nil
else pending=w.t+2 end
end
function g.check(rt,storage,slot,gen)
local rows={}
local failures=0
local function check(title,ok,why)
if not ok then failures+=1 end
table.insert(rows,title..": "..(if ok then "OK" else why))
end
local api=vise.gameui
local ok,n=pcall(api and api.save_get,"InPerpetuitySlot")
check("Story "..tostring(slot),ok and n==gen and gen>0,"reload save")
check("Storage",storage and not storage.deferred and not storage.failure and not rt.noSave,"check disk and vise.log")
if storage and storage.budget then
local b=storage.budget
table.insert(rows,b.summary())
if b.rolling or b.used>=983040 then
table.insert(rows,"Check vise.ini [luau] max_storage_bytes = 1048576")
end
end
check("Controller",vise.input and vise.input.pad_axis,"keyboard only")
local bank=true
for _,k in ipairs({"_BANK_ROOM","_GET_BANK_BALANCE","_BANK_CREDIT"})do
local found,id=pcall(vise.native.resolve,"VISE::"..k)
if not found or not id or id=="" then bank=false end
end
check("BuckMe",bank or rt.bankReady,"credits will queue")
check("Menu",not rt.drawFault,"reopen after reset")
table.insert(rows,string.format("Longest update %.1f ms",rt.worstTick or 0))
return if failures==0 then "Ready" else failures.." to check",table.concat(rows,"   /   ")
end
return g
end
return G
end)()

local Campaigns=(function()
return function(vise)
local store,api=vise.storage,vise.gameui
local key,counter="InPerpetuitySlot","PerpetuityTagCounter1"
local self={}
local reserved,forGeneration,previous
local function valid(tag)
return type(tag)=="string" and tag:match("^SAVE%d%d%d%d$")
end
function self.read()
local ok,gen,tag,err=pcall(api and api.save_get,key)
if not ok or type(gen)~="number" or gen<1 then return 0 end
return gen
end
function self.supported()
return false
end
function self.create(gen,expected)
if not self.supported()then return nil,"Waiting for a Story identity. Check the VISE version." end
local now,tag,err=self.read()
if err or now~=gen or tag~=expected then return nil,err or "The Story save changed. Try again." end
local ok,result=pcall(function()
local n=store.get(counter)or 0
if type(n)~="number" or n%1~=0 or n<0 or n>=9999 then return end
local names={}
if store.keys then
for _,k in ipairs((store.campaigns or store.keys)())do
local id=k:match("^(SAVE%d%d%d%d)%.")
if id then names[id]=true end
end
end
local index=store.get("PerpetuitySharing1")
local id
repeat
n+=1
if n>9999 then return end
id=string.format("SAVE%04d",n)
until id~=tag and not names[id]and not store.get(id..".campaign")
and not(index and(index.links[id]or index.archives[id]))
if reserved and gen==forGeneration and expected==previous
and store.get(counter)==reserved and not names[string.format("SAVE%04d",reserved)]then
id=string.format("SAVE%04d",reserved)
else
if store.set(counter,n)~=true then return end
reserved,forGeneration,previous=n,gen,expected
end
if api.save_set(key,gen,id)==true then return id end
end)
if ok and result then reserved=nil return result end
return nil,"Could not reserve a separate Story tag. Check VISE storage and reload."
end
return self
end
end)()

local Runs=(function()
local kinds={"weed","pills","goods"}
local names={weed="Weed",pills="Pills",goods="Contraband"}
local units={weed="bags",pills="boxes",goods="crates"}
local worth={weed=.95,pills=1.12,goods=1}
local function distance(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)end
local function near(a,b,r)return distance(a,b)<=r and math.abs(a.z-b.z)<=14 end
local function valid(v,hi)return type(v)=="number" and v>=0 and v<=hi end
local function clock(s)return string.format("%d:%02d",math.floor(s/60),math.floor(s%60))end
local function loadName(a)return a.n.." "..units[a.kind].." / "..names[a.kind]end
local function product(s)
local n=s.label
if n:find("Weed")then return "weed" end
if n:find("Trap House")or n:find("Lab")or n:find("Meth")then return "pills" end
for _,word in ipairs({"Shipping","Fishing","Boatworks","Boathouse","Carrier Warehouse","June Warehouse","Cigar"})do
if n:find(word)then return "goods" end
end
end
return function(C,S,cfg,venues)
local R={}
local makes,holds,index,poi={},{},{},{}
for i,s in ipairs(C.sites)do
if s.retired or not s.compound then continue end
index[s.compound]=i
makes[i]=product(s)
if s.label:find("Storage")or s.label:find("Stash House")or s.label:find("Safehouse")then holds[i]=true end
end
for _,p in ipairs(venues or{})do if p.poi then poi[p.poi]=p end end
local function enabled(w)return S.enabled(w,"runs")and S.enabled(w,"income")end
local function name(p)return if S.displayName then S.displayName(p)else p.name end
local checked
local function validLoad(a)
return type(a)=="table" and table.find(kinds,a.kind)and valid(a.n,20)and a.n>=1
and a.n%1==0 and valid(a.pay,2000)and a.pay%1==0 and a.pay>0
and index[a.source]and makes[index[a.source]]==a.kind and poi[a.to]
end
local function state(w)
local r=w.runs
if r and r==checked then return r end
if type(r)~="table" then r={}w.runs=r end
if type(r.stock)~="table" then r.stock={}end
for _,k in ipairs(kinds)do
if not valid(r.stock[k],60)then r.stock[k]=0 end
end
if not valid(r.heat,100)then r.heat=0 end
if not valid(r.seed,2147483646)or r.seed<1 then r.seed=(w.rng or 1)%2147483646+1 end
if not valid(r.nextTip,3600)then r.nextTip=1200 end
if not valid(r.refresh,1500)then r.refresh=1500 end
if not valid(r.round,10000000)then r.round=0 end
if not valid(r.done,10000000)then r.done=0 end
if not valid(r.earned,1e12)then r.earned=0 end
if type(r.last)~="string" then r.last=nil end
local t=r.tip
if t and not(type(t)=="table" and C.groups[t.owner]and t.owner~=C.player and makes[index[t.source]]
and valid(t.left,900)and valid(t.n,20)and t.n>=1 and t.n%1==0)then r.tip=nil end
local c=r.courier
if c and not(validLoad(c)and valid(c.left,3600)and valid(c.uid,1e12)
and type(c.lost)=="boolean" and type(c.name)=="string")then r.courier=nil end
local a=r.active
if a and not(validLoad(a)and(a.stage=="collect" or a.stage=="deliver"
and type(a.x)=="number" and type(a.y)=="number" and type(a.z)=="number"
and math.abs(a.x)<20000 and math.abs(a.y)<20000 and math.abs(a.z)<2000
or a.stage=="take" and t and r.tip and t.source==a.source))then r.active=nil end
if not valid(r.sold,60)or not poi[r.buyer]then r.sold=nil r.buyer=nil end
checked=r
return r
end
local function roll(r,n)
r.seed=(r.seed*48271)%2147483647
return r.seed%n+1
end
local function works(w,i,owner)
local b=w.bases[i]
return b and b.owner==owner and owner~="Vacant" and not b.vacantUntil and not b.tasks
end
local function supply(w,kind)
local source,n,storage=nil,0,0
for i,s in ipairs(C.sites)do
if not works(w,i,C.player)then continue end
if makes[i]==kind then source=source or s n+=1 end
if holds[i]then storage+=10 end
end
return source,n,if n>0 then math.min(60,10+n*10+storage)else 0
end
local function sourceOK(w,a)
if a.stage=="deliver" then return true end
local i=index[a.source]
if a.stage=="collect" then return works(w,i,C.player)end
local t=w.runs.tip
return t and t.left>0 and works(w,i,t.owner)and S.mapKnown(w,i)
end
local function busy(w,uid)
local c=w.runs and state(w).courier
return c~=nil and c.uid==uid
end
R.busy=busy
local function idle(w)
for _,p in ipairs(w.crew or{})do
if not p.fallen and not busy(w,p.uid)and not(S.guard and S.guard.active(p.uid)==p.uid)
and not(S.stillHere and S.stillHere(p.uid))then return p end
end
end
local function ground(w,p)
local owner,best=nil,1500
for i,s in ipairs(C.sites)do
if s.retired then continue end
local d=distance(s,p)
if d<best then owner,best=w.bases[i].owner,d end
end
return if owner~=C.player and owner~="Vacant" then owner else nil
end
local buyers={}
local function destinations(w,r,site)
local avoid=w.job and w.job.hunt and w.job.hunt.label
local cached=buyers[site.compound]
if cached and cached.round==r.round and cached.avoid==avoid then return cached.rows end
local bands={{},{},{}}
for _,p in ipairs(venues)do
if not p.poi or p.label==avoid or p.label==site.label then continue end
local d=distance(p,site)
if d>=600 then
table.insert(bands[if d<2500 then 1 elseif d<5000 then 2 else 3],{p=p,d=d})
end
end
local rows={}
for _,list in ipairs(bands)do
table.sort(list,function(a,b)return a.d<b.d end)
end
local function pick(n)
local list=bands[n]
if#list==0 then return end
local i=(site.compound+r.round)%math.min(8,#list)+1
table.insert(rows,table.remove(list,i).p)
end
pick(1)pick(2)pick(3)
for _,n in ipairs({2,1,3})do while#rows<3 and#bands[n]>0 do pick(n)end end
table.sort(rows,function(a,b)return distance(site,a)<distance(site,b)end)
buyers[site.compound]={round=r.round,avoid=avoid,rows=rows}
return rows
end
local function quote(w,r,site,kind,n,buyer)
local list=destinations(w,r,site)
local p=list[buyer]or list[1]
if not p then return end
local km=distance(site,p)/1000
local owner=ground(w,p)
local odds=math.clamp(math.floor(6+2.5*math.min(km,8)+(if owner=="Independent" then 14 elseif owner then 30 else 0)+r.heat*.35),5,85)
local each=(34+9*math.min(km,5.5))*worth[kind]*(if owner and owner~="Independent" then 1.2 elseif owner then 1.1 else 1)
local demand=if r.buyer==p.poi then 1-math.min(.6,(r.sold or 0)*.025)else 1
local pay=math.floor(math.clamp(each,35,100)*demand*n/10+.5)*10
return{source=site.compound,kind=kind,n=n,to=p.poi,pay=pay,odds=math.clamp(math.floor(odds*.45),4,45),
seconds=math.floor(240+60*math.min(km,40)),km=km,market=#list}
end
local function commit(w,save,change)
local r=state(w)
local before=table.clone(r)
before.stock=table.clone(r.stock)
local pending=w.pending
change(r)
local ok,stored=pcall(save)
if ok and stored==true then return true end
w.runs,checked,w.pending=before,before,pending
return false,"Save failed. No change made."
end
local function announce(w,title,msg)
if S.say then S.say(w,title,msg)end
end
local function settle(w,save,field,lost)
local r=state(w)
local a=r[field]
if not a or(field=="active" and a.stage~="deliver")then return end
local detail=(a.name and a.name.." / " or "")..names[a.kind].." / "..poi[a.to].label
local note=if lost then detail.." / "..lost else detail.." / +$"..a.pay
local ok,msg=commit(w,save,function(data)
data[field]=nil
data.last=note
data.heat=math.min(100,data.heat+(if lost then 5 else 8+a.n*.5))
if not lost then
data.sold=math.min(60,(if data.buyer==a.to then data.sold or 0 else 0)+a.n)
data.buyer=a.to
data.done+=1 data.earned+=a.pay w.pending+=a.pay
end
end)
if ok then announce(w,if lost then "Run lost" else "Delivered",note)end
return ok,msg
end
local function available(w,r,kind)
local site,_,cap=supply(w,kind)
local n=math.min(20,math.floor(r.stock[kind]))
return site,n,cap
end
local function rival(w,r)
local t=r.tip
if t and t.left>0 then
local i=index[t.source]
if works(w,i,t.owner)and S.mapKnown(w,i)then return C.sites[i],makes[i]end
end
end
local function productAt(w,r,t)
local k=t.product
if not k then
for i,kind in ipairs(kinds)do
local site,n=available(w,r,kind)
if site and(not k or n>0)then k=i end
if n>0 and site then break end
end
end
return k or 1
end
local function terms(w,r,t)
local k=productAt(w,r,t)
local kind=kinds[k]
local from,n,cap=available(w,r,kind)
local a=from and quote(w,r,from,kind,n,t.buyer or 1)
return k,kind,from,n,cap,a
end
function R.destination(w,rt)
if not w.runs or not enabled(w)then return end
local a=state(w).active
if not a or not sourceOK(w,a)then return end
if a.stage=="deliver" and rt and rt.runRecovery then return rt.runRecovery,"Recover" end
local p=if a.stage=="deliver" then poi[a.to]else C.sites[index[a.source]]
return p,if a.stage=="deliver" then "Deliver" elseif a.stage=="take" then "Intercept" else "Collect"
end
local function dispatch(w,rt,save,a,crew)
local r=state(w)
local p=if crew then idle(w)else nil
if crew then
if r.courier then return false,"A delivery is still out." end
if not p then return false,"Hire a free reserve in Crew." end
a.uid=p.uid a.name=name(p)
a.pay=math.floor(a.pay*.5/10+.5)*10 a.left=a.seconds
else a.stage=a.stage or "collect" end
local ok,why=commit(w,save,function(data)
if crew then
data.stock[a.kind]-=a.n
a.lost=roll(data,100)<=a.odds
data.courier=a
else data.active=a end
end)
if not ok then return false,why end
if crew then return true,a.name.." left for "..poi[a.to].label.."." end
rt.runGPS=true
return true,if a.stage=="take" then "Intercept the shipment at the marked site." else "Stop at the marked site to load the vehicle."
end
function R.choose(w,t,rt,k,save)
if not enabled(w)then return false,"Enable Operations, income and Drug runs in Gameplay." end
local r=state(w)
if r.active then
if k==1 then rt.runGPS=true t.dump=nil return true,"Delivery icon selected. Existing waypoints stay in place." end
if k~=2 then return false end
if r.active.stage=="deliver" and not t.dump then
t.dump=true
return false,"The load will be lost. Select again to confirm."
end
t.dump=nil
local ok,why=commit(w,save,function(data)data.active=nil end)
if ok then R.detach(rt)return true,"Run canceled." end
return false,why
end
local slot,kind,site,n,cap,a=terms(w,r,t)
if k==1 then t.product=slot%3+1 t.buyer=1 return true end
if k==2 and a then t.buyer=(t.buyer or 1)%a.market+1 return true end
if k==5 then
local p,key=rival(w,r)
if not p then return false,"No active shipment at a known operation." end
local steal=quote(w,r,p,key,r.tip.n,1)
if not steal then return false,"No buyer available." end
steal.stage="take"
return dispatch(w,rt,save,steal,false)
end
if not site then return false,"Take a site producing "..names[kind]:lower().." first." end
if not a or n<1 then return false,"No stock ready to load yet." end
if k==3 or k==4 then return dispatch(w,rt,save,a,k==4)end
return false
end
function R.panel(w,t,rt)
local rows={}
local function item(label,value,hint)
table.insert(rows,{label=label,value=value,hint=hint})
end
if not enabled(w)then
item("Drug runs","Paused","Enable Operations, Operation income and Drug runs in Gameplay. Stock, cargo and delivery times are held.")
return{rows=rows,summary="On hold",note="Current loads are safe."}
end
local r=state(w)
local a=r.active
local heat=if r.heat>=65 then "high" elseif r.heat>=30 then "medium" else "low"
local summary="Heat "..heat.."    /    "..r.done.." delivered    /    $"..r.earned.." earned"
local note=r.last or "A reserve can run one extra load while you drive."
if r.courier then
local c=r.courier
note=c.name.."  /  "..poi[c.to].label.."  /  "..clock(c.left).." left"
end
if a then
local point,stage=R.destination(w,rt)
local help=if a.stage=="take" then "Clear the posted defenders, then walk up on foot. Get the load to the buyer by car."
elseif a.stage=="deliver" then "Stop in the loaded vehicle at the buyer. Lose any wanted level first."
else "Drive to the site and stop for two seconds without a wanted level."
item("GPS",if point then stage.." / "..point.label else "Site no longer available",rt.runHint or help)
item(if a.stage=="deliver" then "Abandon load" else "Cancel run",
if a.stage=="deliver" then "Lose this cargo" else "No charge","Canceling after pickup loses the cargo.")
summary=loadName(a).."    /    $"..a.pay.." at "..poi[a.to].label
if a.stage=="take" and r.tip then summary..="    /    "..clock(r.tip.left)end
return{rows=rows,summary=summary,note=note,help=help}
end
local _,kind,from,n,cap,b=terms(w,r,t)
local producer=if kind=="weed" then "Weed grows" elseif kind=="pills" then "Labs and trap houses" else "Shipping, fishing and warehouses"
local detail=if from then from.label.."   /   Loads hold up to 20 "..units[kind].."." else producer.." supply "..names[kind]:lower().."."
item("Product",names[kind].."   "..math.floor(r.stock[kind]).." / "..cap,detail.." Select to change product.")
item("Buyer",if b then poi[b.to].label.."   "..string.format("%.1f km",b.km)else "No source",
if b and r.buyer==b.to then "Demand here is down after your last sale. Select a new buyer or let demand recover."
else "Select to cycle buyers. Longer trips into rival ground pay more. Heat raises the chance of losing a crew load.")
item("Drive myself",if b then n.." "..units[kind].."   /   $"..b.pay else "No stock",
"Load at your site. Stop at the buyer without a wanted level. Losing your car or going down costs the load.")
local p=idle(w)
item("Send crew",if r.courier then "Courier out" elseif not p then "No free reserve"
elseif b then "$"..(math.floor(b.pay*.5/10+.5)*10).."   /   "..b.odds.."% loss   /   "..clock(b.seconds)else "No stock",
if r.courier then "Your courier returns automatically. Only one can be out at a time."
elseif p then name(p).." takes half the pay. Only cargo is at risk."
else "Hire a free recruit or dismiss your bodyguard first.")
local steal,key=rival(w,r)
item("Intercept",if steal then steal.label.."   /   "..clock(r.tip.left)else "No shipment",
if steal then C.groups[r.tip.owner].label.." have "..r.tip.n.." "..units[key]..". Clear the site and collect on foot."
else "Discover rival producers for a chance to intercept their next shipment.")
return{rows=rows,summary=summary,note=note,help=detail}
end
local function rivalTip(w,r)
local sites={}
for i,s in ipairs(C.sites)do
if not makes[i]or not S.mapKnown(w,i)then continue end
local b=w.bases[i]
if b.owner~=C.player and works(w,i,b.owner)and not b.head.due and not(w.claim and w.claim.site==i)
and not(w.war and w.war.site==i)then table.insert(sites,i)end
end
r.nextTip=1200
if#sites==0 then return end
local i=sites[roll(r,#sites)]
local s,b=C.sites[i],w.bases[i]
r.tip={source=s.compound,owner=b.owner,n=8+roll(r,8),left=900}
announce(w,"Shipment",C.groups[b.owner].label.." / "..s.label..". Intercept in Crew > Runs within 15 minutes.")
end
local function cleared(rt,a,owner)
local s=rt.scene
if not s or s.i~=index[a.source]or s.owner~=owner or s.battle or s.handoff or s.pendingPost or s.unseen then return false end
if s.guest and s.guest:pending_count()>0 then return false end
local present=false
for _,p in ipairs(rt.actors or{})do
if p.owner~=owner or p.role=="raider" then continue end
if p.unknown or p.unreadable or not p.killed or not p.identity then return false end
present=true
end
return present
end
local function production(w,r,dt)
for _,kind in ipairs(kinds)do
local _,n,cap=supply(w,kind)
if n==0 then
if r.stock[kind]>=1 then announce(w,"Stock lost",names[kind].." went with your last producer.")end
r.stock[kind]=0
elseif r.stock[kind]<cap then
r.stock[kind]=math.min(cap,r.stock[kind]+dt*n*4/600)
end
end
r.heat=math.max(0,r.heat-dt/45)
if r.sold then
r.sold-=dt/60
if r.sold<=0 then r.sold=nil r.buyer=nil end
end
r.refresh-=dt
if r.refresh<=0 then r.round+=1 r.refresh=1500 end
if r.tip then
r.tip.left=math.max(0,r.tip.left-dt)
if not rival(w,r)then r.tip=nil r.nextTip=1500+roll(r,900)end
elseif not r.active then
r.nextTip-=dt
if r.nextTip<=0 then rivalTip(w,r)end
end
end
function R.detach(rt)
if rt then
rt.runHold,rt.runHint,rt.runCar,rt.runModel,rt.runGPS,rt.runDrop=nil,nil,nil,nil,nil,nil
rt.runRecovery,rt.runWarn,rt.production=nil,nil,nil
end
end
function R.death(w,rt,save)
if not w or not w.runs or not enabled(w)then return end
local a=state(w).active
if a and a.stage=="deliver" then
local ok=settle(w,save,"active","You went down.")
if ok then R.detach(rt)else rt.runDrop="You went down." end
end
rt.runHold=nil
end
local function field(w,r,rt,dt,call,save)
local a=r.active
local function wait(s)
rt.runHold=nil
if rt.runHint~=s then
rt.runHint=s
if s and(not rt.runWarn or w.t>=rt.runWarn)then
announce(w,"Drug run",s)rt.runWarn=w.t+12
end
end
end
if not sourceOK(w,a)then
r.active=nil R.detach(rt)
announce(w,"Run canceled","The pickup is no longer available.")
return
end
local target=if a.stage=="deliver" then poi[a.to]else C.sites[index[a.source]]
local close=near(rt,target,if a.stage=="collect" then 64 elseif a.stage=="take" then 38 else 44)
if a.stage=="deliver" then
local h=rt.runCar
if h then
local exists=call("ENTITY::DOES_ENTITY_EXIST","h->b",h)
if exists==nil then return wait(nil)end
if not exists or(rt.runModel and call("ENTITY::GET_ENTITY_MODEL","h->u64",h)~=rt.runModel)then
rt.runCar=nil
elseif call("ENTITY::IS_ENTITY_DEAD","h->b",h)==true then
rt.runDrop="The vehicle was destroyed."
end
end
if rt.runDrop then
if settle(w,save,"active",rt.runDrop)then R.detach(rt)end
return
end
if rt.runCar and rt.runCar==rt.car then
a.x,a.y,a.z=rt.x,rt.y,rt.z
elseif rt.runCar then
local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",rt.runCar,true)
if x and y and z then a.x,a.y,a.z=x,y,z end
end
if(not rt.car or rt.car~=rt.runCar)and not near(rt,a,if rt.runCar then 12 else 60)then
if not rt.runRecovery or distance(rt.runRecovery,a)>25 then
rt.runRecovery={x=a.x,y=a.y,z=a.z,label="Parked cargo"}
end
return wait("Return to your cargo. Park beside it to change vehicles.")
end
if rt.runRecovery then rt.runRecovery=nil rt.runGPS=true end
if rt.car and rt.car~=rt.runCar then
local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",rt.car)
if not speed or speed>1.5 or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",rt.car,-1)~=rt.me then
return wait("Stop beside the cargo to transfer it.")
end
rt.runCar=rt.car rt.runModel=call("ENTITY::GET_ENTITY_MODEL","h->u64",rt.car)
end
end
if not close then return wait(nil)end
if a.stage=="take" then
if not cleared(rt,a,r.tip.owner)then return wait("Clear the shipment guards before collecting on foot.")end
if rt.car then return wait("Exit the vehicle to take the shipment.")end
else
if not rt.car or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",rt.car,-1)~=rt.me then
return wait("Stop here in the driver's seat.")
end
if call("ENTITY::IS_ENTITY_DEAD","h->b",rt.car)~=false then return wait(nil)end
local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",rt.car)
if not speed or speed>1.5 then return wait("Stop for two seconds to transfer the load.")end
end
if call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me)~=0 then return wait("Lose the police before the handoff.")end
if rt.calmAt and rt.calmAt>w.t or(rt.scene and rt.scene.battle)then return wait("Wait for the fighting to end.")end
rt.runHold=(rt.runHold or 0)+math.min(dt,.25)
if rt.runHold<2 then return end
rt.runHold=nil
if a.stage=="deliver" then
if settle(w,save,"active")then R.detach(rt)end
return
end
if a.stage=="collect" and r.stock[a.kind]<a.n then return wait("Stock changed. Cancel and select a new load.")end
local ok=commit(w,save,function(data)
data.active=table.clone(a)
if a.stage=="collect" then data.stock[a.kind]-=a.n
else data.tip=nil data.nextTip=1500+roll(data,900)end
data.active.stage="deliver"
data.active.x,data.active.y,data.active.z=rt.x,rt.y,rt.z
end)
if ok then
rt.runCar,rt.runHint,rt.runGPS=rt.car,nil,true
if rt.car then rt.runModel=call("ENTITY::GET_ENTITY_MODEL","h->u64",rt.car)end
announce(w,"Loaded",loadName(a).." to "..poi[a.to].label..". Stop there for $"..a.pay..".")
end
end
function R.tick(w,dt,rt,call,save,play)
if not enabled(w)or not play or dt<=0 or rt.noSave then rt.runHold=nil return end
local r=state(w)
rt.production=(rt.production or 0)+dt
if rt.production>=1 then production(w,r,rt.production)rt.production=0 end
local c=r.courier
if c then
c.left=math.max(0,c.left-dt)
if c.left<=0 then
local p,i=S.crew.find(w,c.uid)
local lost=if not p or i~=0 or p.fallen then "Courier unavailable."
elseif c.lost then "Cargo lost. Courier safe." else nil
settle(w,save,"courier",lost)
return
end
end
if r.active then field(w,r,rt,dt,call,save)end
end
return R
end
end)()

local Archive=(function()
local A={}
local sessions=setmetatable({},{__mode="k"})
local PAGE=18
function A.enabled(w)
return sessions[w]~=nil
end
local function balances(w)
return{cash=w.pending or 0,paid=w.banked or 0,reserve=w.families.Crew.funds,receipt=w.receipt}
end
function A.bind(w,storage)
sessions[w]=if storage.native then{db=storage,cache={},dirty={},cold={},fifo={},size=0,
wallet="cash."..storage.slot,prior=balances(w)}else nil
end
local function event(topic,r)
if type(r)~="table" or type(r.at)~="number" or r.at~=r.at then return false end
if topic=="bond" then
return(r.kind=="friend" or r.kind=="loss" or r.kind=="dead")
and type(r.uid)=="number" and type(r.name)=="string"
and(r.killer==nil or type(r.killer)=="number")
and(r.by==nil or type(r.by)=="string")
and(r.owner==nil or type(r.owner)=="string")
and(r.player==nil or type(r.player)=="boolean")
elseif topic=="vehicle" then
return type(r.kind)=="string" and type(r.text)=="string"
and(r.id==nil or type(r.id)=="string")
elseif topic=="family" then
return type(r.kind)=="string" and type(r.count)=="number" and r.count>=0
and type(r.site)=="number" and r.site>=0 and r.site%1==0
and type(r.peak)=="number" and r.peak>=r.count
and type(r.gain)=="number" and r.gain>=0 and type(r.loss)=="number" and r.loss>=0
and(r.name==nil or type(r.name)=="string")and(r.uid==nil or type(r.uid)=="number")
and(r.other==nil or type(r.other)=="string")
elseif topic=="pocket" then
return type(r.text)=="string" and type(r.cash)=="number" and r.cash>=0 and r.cash<=60
and(r.due==nil or(type(r.due)=="number" and type(r.name)=="string" and type(r.cause)=="string"))
end
return false
end
local function read(s,key)
local ok,page=pcall(s.db.get,key)
if not ok then s.failed=true return end
if page==nil then return{id=0,rows={}}end
if type(page)~="table" or type(page.id)~="number" or page.id<0 or page.id%1~=0
or type(page.rows)~="table" or#page.rows>PAGE then s.failed=true return end
local topic=key:match("^archive%.(%w+)")
for _,r in ipairs(page.rows)do
if type(r)~="table" or type(r.at)~="number" then s.failed=true return end
if topic=="bond" or topic=="vehicle" or topic=="family" or topic=="pocket" then
if not event(topic,r)then s.failed=true return end
elseif topic=="person" then
if type(r.text)~="string" then s.failed=true return end
elseif topic=="site" then
if type(r.owner)~="string" or type(r.uid)~="number" or(r.uid~=0 and type(r.name)~="string")then s.failed=true return end
elseif topic=="fleet" then
if type(r.kind)~="string" or type(r.model)~="string" or type(r.label)~="string" then s.failed=true return end
elseif type(r.delta)~="number" or type(r.balance)~="number" or type(r.label)~="string" then
s.failed=true return
end
end
return page
end
local function stream(s,k)
local key="archive."..k
if s.cache[key]then return s.cache[key],key end
local p=read(s,key)
if not p then return end
if s.size>=96 then
for name in pairs(s.cache)do
if not s.dirty[name]then s.cache[name]=nil s.size-=1 break end
end
end
s.size+=1
s.cache[key]=p
return p,key
end
local function push(s,page,key,row)
if#page.rows==PAGE then
s.dirty[key.."."..page.id]={id=page.id,rows=page.rows}
page.id+=1
page.rows={}
end
table.insert(page.rows,1,row)
s.dirty[key]=page
end
local function window(s,k,first,len)
local page,key=stream(s,k)
if not page then return{},0,0 end
local n=#page.rows+page.id*PAGE
local offset=math.clamp(first or 0,0,math.max(0,n-len))
local rows={}
for i=offset+1,math.min(n,offset+len)do
local j=i-#page.rows-1
if j<0 then table.insert(rows,page.rows[i])continue end
local id=page.id-1-math.floor(j/PAGE)
local h=key.."."..id
local block=s.dirty[h]or s.cold[h]
if not block then
block=read(s,h)
if not block or block.id~=id or#block.rows~=PAGE then s.failed=true break end
if#s.fifo==12 then s.cold[table.remove(s.fifo,1)]=nil end
table.insert(s.fifo,h)
s.cold[h]=block
end
table.insert(rows,block.rows[j%PAGE+1])
end
return rows,n,offset
end
function A.append(w,topic,id,row)
local s=sessions[w]
if not s or not id or not event(topic,row)then return false end
local page,key=stream(s,topic.."."..id)
if not page then return false end
push(s,page,key,table.clone(row))
return true
end
function A.page(w,topic,id,offset,len)
local s=sessions[w]
if not s or not id then return{},0,0 end
return window(s,topic.."."..id,offset,len)
end
local function ledger(s,k,items,storage)
if#items==0 then return true end
local old,key=stream(s,k)
if not old then return false end
local page={id=old.id,rows=table.clone(old.rows)}
for _,entry in ipairs(items)do
if#page.rows==PAGE then
if not storage.set(key.."."..page.id,page)then return false end
page={id=page.id+1,rows={}}
end
table.insert(page.rows,1,entry)
end
if not storage.set(key,page)then return false end
s.draft.pages[key]=page
return true
end
function A.save(w)
local s=sessions[w]
if not s then return true end
if s.failed then return false end
local now,prior=balances(w),s.prior
s.draft={balance=now,pages={}}
for key,p in pairs(s.dirty)do if not s.db.set(key,p)then return false end end
local at=math.floor(w.world)
local reserves=now.reserve-prior.reserve
if reserves~=0 then
local f=w.families.Crew
local reason=if f.change==reserves and f.reason then f.reason else "Net reserve change"
if not ledger(s,"reserves",{{at=at,label=reason,delta=reserves,balance=now.reserve}},s.db)then return false end
end
local entries={}
local credit=now.paid-prior.paid
local earnings=now.cash-prior.cash+credit
if earnings~=0 then
local label=if earnings==-reserves then(if reserves>0 then "To reserves" else "From reserves")
elseif earnings>0 then "Earnings" else "Earnings adjustment"
table.insert(entries,{at=at,label=label,delta=earnings,balance=now.cash+credit})
end
if credit~=0 then
local confirmed=now.receipt and now.receipt~=prior.receipt and now.receipt.amount==credit
table.insert(entries,{at=at,label=if confirmed then "BuckMe deposit" else "Transfer unverified",
delta=-credit,balance=now.cash,confirmed=confirmed==true})
end
return ledger(s,s.wallet,entries,s.db)
end
function A.saved(w)
local s=sessions[w]
if not s or not s.draft then return end
for key,p in pairs(s.draft.pages)do s.cache[key]=p end
s.prior=s.draft.balance
s.draft=nil
table.clear(s.dirty)
if s.size>96 then
for key in pairs(s.cache)do
s.cache[key]=nil s.size-=1
if s.size<=96 then break end
end
end
end
function A.funds(w,personal,first,len)
local s=sessions[w]
if not s then return end
return window(s,if personal then s.wallet else "reserves",first,len)
end
function A.track(w,i,lookup,at,b)
local s=sessions[w]
if not s then return end
local page,key=stream(s,"site."..i)
if not page then return end
if#page.rows==0 then
local old=lookup(w,i)
for n=#old,1,-1 do push(s,page,key,old[n])end
end
local empty=b.head.due or b.owner=="Vacant"
local uid=if empty then 0 else b.head.uid
local last=page.rows[1]
if not last or last.owner~=b.owner or last.uid~=uid then
push(s,page,key,{at=math.floor(at),owner=b.owner,uid=uid,name=if uid~=0 then b.head.name else nil})
end
end
function A.site(w,i,C,lookup,offset)
local s=sessions[w]
if s then
local rows,total,first=window(s,"site."..i,offset,6)
if total>0 then
for n,r in ipairs(rows)do
rows[n]=table.clone(r)
rows[n].label=(C.groups[r.owner]or{}).label or r.owner
end
return rows,total,first
end
end
local rows=lookup(w,i)
return rows,#rows,0
end
function A.contact(w,id,text,old)
local s=sessions[w]
if not s or not id or not text then return end
local page,key=stream(s,"person."..id)
if not page then return end
if#page.rows==0 then
for _,field in ipairs({"first","turn","latest"})do
local line=old[field]
if line then push(s,page,key,{at=-1,text=line})end
end
end
local last=page.rows[1]
local at=math.floor(w.world)
if last and last.text==text and at-last.at<60 then return end
push(s,page,key,{at=at,text=text})
end
function A.contacts(w,id,first,len)
local s=sessions[w]
if s then return window(s,"person."..id,first,len or 4)end
end
local names={
BF0A70C52349C98F="Stanier G2",AC66DA55BED1EB5F="Baller",
BBE573F0B7DA49A8="Double-T",["10D323D555AC74DB"]="Sanchez",
CA0D7CD291657C2A="Dingus Como",["10880FEC5B245C35"]="Airgator",
["7261F9EAA39B720E"]="Maverick"
}
function A.vehicle(w,who,model,kind,place,id)
local s=sessions[w]
if not s or not who or type(model)~="string" then return end
local code=model:upper():match("^0X(%x+)$")
if not code or#code~=16 or code=="0000000000000000" then return end
local page,key=stream(s,"fleet."..who)
if not page then return end
local r=page.rows[1]
if r and r.id==id and r.model==code and r.kind==kind and r.place==place and w.world-r.at<600 then return end
push(s,page,key,{at=math.floor(w.world),model=code,kind=kind,place=place,
id=id,label=(names[code]or("Model "..code:sub(-8)))..(if id then " #"..id else "")})
return page.rows[1]
end
function A.driver(w,id,h,call,place)
if not sessions[w]then return end
local car=call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",h,false)
if type(car)~="string" or#car~=16 or car==string.rep("\0",16)then return end
if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,-1)~=h then return end
A.vehicle(w,id,call("ENTITY::GET_ENTITY_MODEL","h->u64",car),"Driving",place)
end
function A.fleet(w,who)
local s=sessions[w]
if not s then return end
local rows=window(s,"fleet."..who,0,1)
return rows[1]
end
return A
end)()

local Bonds=(function()
local duty=Duty or require("./duty")
local A=Archive or require("./archive")
local B={}
local function valid(p)
return p and type(p.uid)=="number" and p.uid>0 and type(p.name)=="string" and p.name~=""
end
local zero=string.rep("\0",16)
function B.source(w,rt,transient,handle,uid,call,exists,norm)
local h=handle and call("PED::GET_PED_SOURCE_OF_DEATH","h->h",handle)
if not h or h==0 or h==zero or h==handle then return false end
if h==rt.me then return true end
if h==rt.car then return rt.me~=nil and call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",h,-1)==rt.me end
local s=rt.scene
if s and s.hold and s.hold[h]then return false end
local a=s and s.roster and s.roster[h]
if not a then a=duty.byHandle(rt,h)end
local v=rt.scouts
if not a and v then
if v.reserved and v.reserved.h==h then return false end
if v.boss and v.boss.h==h then
local b=w.bases[v.boss.branch]
if not w.war or w.war~=v.attack or not b or b.head~=v.boss.identity or b.owner~=v.boss.owner then return false end
a=v.boss
end
end
if not a and rt.visit then
for _,row in ipairs(rt.visit.actors or{})do if row.h==h then a=row break end end
end
if not a and rt.enc then
a=if rt.enc.h==h then rt.enc elseif rt.enc.peer==h then rt.enc.contact else nil
end
a=a or transient[h]
if not a or a.h~=h or not valid(a.identity)or a.identity.uid==uid or not w.families[a.owner]
or not exists(h)or call("ENTITY::IS_ENTITY_A_PED","h->b",h)~=true
or call("PED::IS_PED_HUMAN","h->b",h)~=true or call("PED::IS_PED_A_PLAYER","h->b",h)==true
or call("PED::_IS_PED_A_COP","h->b",h)==true then return false end
local expected=a.postModel or a.model or a.identity.look
local model=norm(call("ENTITY::GET_ENTITY_MODEL","h->u64",h))
if not expected or model=="" or norm(expected)~=model then return false end
return false,{uid=a.identity.uid,name=a.identity.name,owner=a.owner}
end

local function latest(w,id)
if not A.enabled(w)then return end
local rows=A.page(w,"bond",id,0,1)
return rows[1]
end
function B.partner(w,id)
local row=latest(w,id)
if row and row.kind=="friend" and valid(row)and row.uid~=id then
local back=latest(w,row.uid)
if back and back.kind=="friend" and back.uid==id then return row.uid,row end
end
end
function B.pair(w,r,q)
if not valid(r)or not valid(q)or r.uid==q.uid then return end
local a,b=latest(w,r.uid),latest(w,q.uid)
if(a and a.kind=="dead")or(b and b.kind=="dead")then return end
if(a and a.kind=="friend")or(b and b.kind=="friend")then
return a and b and a.kind=="friend" and b.kind=="friend" and a.uid==q.uid and b.uid==r.uid
end
A.append(w,"bond",r.uid,{at=w.world,kind="friend",uid=q.uid,name=q.name})
A.append(w,"bond",q.uid,{at=w.world,kind="friend",uid=r.uid,name=r.name})
return true
end
function B.post(C,S,w,s,a,memory,pos,dead)
if s.linked or s.battle or not s.roster or w.claim or a.owner==C.player or a.role~="guard" or a.unnamed
or a.staff or a.fought or a.lastState~="Seen" or not S.enabled(w,"sites")then return end
local b=w.bases[s.i]
if b.owner~=a.owner or not b.vets or not table.find(b.vets,a.identity)then return end
local other=s.partner
s.partner=a
if not other or other==a or other.owner~=a.owner or other.lastState~="Seen" or other.fought
or s.roster[other.h]~=other or not table.find(b.vets,other.identity)or dead(other.h)~=false then return end
local x,y,z=pos(a.h)
local u,v,h=pos(other.h)
if z and h and(x-u)^2+(y-v)^2+(z-h)^2<=10^2 and memory.pair(other.identity,a.identity)then
s.linked=true s.partner=nil
end
end

function B.restore(w,p,index,touch,gang)
local r=index[p.uid]
if(r and(r.dead or r.friend))or not gang or not A.enabled(w)then return r end
local id,row=B.partner(w,p.uid)
if not id then return r end
local q=index[id]
if q and(q.dead or q.friend)then return r end
r=touch(p)
q=touch(row)
r.friend=q.uid q.friend=r.uid
return r
end
function B.protected(C,S,w,q)
if q.peace or q.ally or(S.crew and S.crew.find(w,q.uid))then return true end
for _,b in ipairs(w.bases)do
if b.owner~=C.player then continue end
if b.head.uid==q.uid then return true end
for _,p in ipairs(b.vets or{})do if p.uid==q.uid then return true end end
end
return false
end
function B.loss(w,r,q,player,killer)
local row={at=w.world,kind="loss",uid=r.uid,name=r.name,site=q.lossSite}
if player then row.player=true
elseif valid(killer)and killer.uid~=r.uid and w.families[killer.owner]then
row.killer=killer.uid row.by=killer.name row.owner=killer.owner
end
A.append(w,"bond",q.uid,row)
A.append(w,"bond",r.uid,{at=w.world,kind="dead",uid=q.uid,name=q.name})
q.lossBy=row.by
if row.by then
if row.killer==q.uid then return "Killed their friend "..r.name,q.name.." killed their friend." end
return row.by.." killed their friend "..r.name,q.name.." lost a friend to "..row.by.."."
end
if q.blames then return "Blames you for the death of "..r.name,"Their friend "..q.name.." blames you." end
return(if player then "You killed their friend " else "Lost a friend, ")..r.name,"Their friend "..q.name.." is in mourning."
end
function B.recall(w,id)
if not A.enabled(w)then
for _,q in ipairs(w.links or{})do
if q.uid==id and not q.dead and q.loss and(q.blames or(q.lossBy and q.lossBy~=q.name))then
return{name=q.loss,by=q.lossBy,player=q.blames}
end
end
return
end
local rows=A.page(w,"bond",id,0,2)
if rows[1]and rows[1].kind=="dead" then return end
for _,r in ipairs(rows)do
if r.kind=="loss" and valid(r)and r.uid~=id and r.killer~=id and r.killer~=r.uid
and(r.player or(r.killer and r.by))then
local death=latest(w,r.uid)
if death and death.kind=="dead" and death.uid==id and death.at==r.at then return r end
end
end
end
function B.greeting(r,peace)
if not r then return end
if r.player and peace then return "We're good. I still miss "..r.name.."." end
if r.player then return "I remember "..r.name..". You took a friend from me." end
return r.by.." killed my friend "..r.name.."."
end
function B.prospect(C,S,w,id,source,r)
if not r or not r.killer or r.player or r.killer==source or w.seek or id==C.player or not w.families[id]
or not S.enabled(w,"sites")or not S.enabled(w,"questions")or r.owner==C.player or not w.families[r.owner]
or r.owner==id or S.relation(w,id,r.owner)>=0 or(S.peaceful and S.peaceful(r.killer))
or S.tactics.truce(w,r.owner,C.player)then return end
return r.killer
end
return B
end)()

local Circumstances=(function()
local A=Archive or require("./archive")
local P={}
local day=86400
local reasons={
aid="You treated their wounds",rescue="You saved them from an execution",
escape="You helped them leave their gang",shakedown="You stopped a shakedown"
}
function P.reason(why)
return if why=="aid" or not reasons[why]then "You got them back on their feet" else reasons[why]
end
local function get(w,id)
if not id or not A.enabled(w)then return end
local row=A.page(w,"pocket",id,0,1)[1]
if row and type(row.cash)=="number" then return row end
end
local function copy(w,id)
local old=get(w,id)
return if old then table.clone(old)else{cash=12+id*17%37}
end
local function save(w,id,row,line)
row.at=math.floor(w.world)
row.text=line
return A.append(w,"pocket",id,row)
end
function P.summary(w,id)
local r=get(w,id)
if not r or r.dead then return end
local state=if r.cash<10 then "Short on cash" elseif r.cash>=30 then "Money set aside" else "Getting by"
if r.due then return state.." / Remembers your help" end
if r.repaid then return state.." / Favor returned" end
return state
end
local function remove(w,id)
local d=w.life
local list=d and d.favors
local n=list and table.find(list,id)
if n then
table.remove(list,n)
if#list==0 then d.favors=nil d.tryFavor=nil d.cursorFavor=nil d.cursorTip=nil end
end
end
function P.cancel(w,id,dead,hurt)
if not A.enabled(w)or not id then return end
if not hurt and not(type(w.life)=="table" and w.life.favors and table.find(w.life.favors,id))then return end
local r=copy(w,id)
if r.dead or(not r.due and(not hurt or r.hurt))then return end
if hurt then r.hurt=true r.cash=math.max(0,r.cash-18)end
r.dead=dead or nil
r.closed=true r.due=nil
if save(w,id,r,if hurt then "Recovery expenses" elseif dead then "Died before returning a favor" else "Fell out with you")then
remove(w,id)
end
end
function P.guardDown(w,id,h,me,car,call)
if not A.enabled(w)then return end
local source=call("ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY","h->h",h)
if source and source~=0 and source~=string.rep("\0",16)and(source==me or source==car)then
P.cancel(w,id,false,true)
end
end
function P.shakedown(w,p)
if not A.enabled(w)or not p or not p.uid then return end
local r=copy(w,p.uid)
if r.cash<20 then
save(w,p.uid,r,"Short on money, risked running from a collector")
return true
end
r.cash=0
save(w,p.uid,r,"Lost their spending money to a shakedown")
return false
end
function P.help(w,p,why,owner,site)
if not A.enabled(w)or not p or not p.uid or p.fallen or(p.grudge or 0)>0 then return end
local r=copy(w,p.uid)
if r.closed or r.due or r.dead then return end
why=why or "aid"
local bill=if why=="aid" then 18 elseif why=="escape" then 24 else 0
r.cash=math.max(0,r.cash-bill)
r.due=math.ceil(w.world)+day*2
r.cause=reasons[why]or reasons.aid
r.name=p.name r.owner=owner r.site=site
if not save(w,p.uid,r,r.cause)then return end
if type(w.life)~="table" then w.life={}end
local d=w.life
d.favors=d.favors or{}
table.insert(d.favors,p.uid)
d.tryFavor=d.tryFavor or r.due
end
function P.eager(w,id)
local list=type(w.life)=="table" and w.life.favors
if not list or not table.find(list,id)then return false end
local r=get(w,id)
return r and r.due and r.cash<10
end
function P.payroll(w,list,withheld)
if withheld<=0 or not A.enabled(w)then return end
local hires=list(w)
if#hires==0 then return end
local share=withheld/#hires
for _,hire in ipairs(hires)do
local id=hire.person.uid
local r=copy(w,id)
if r.dead or r.cash>=60 then continue end
local before=r.cash
r.cash=math.min(60,before+share)
if save(w,id,r,"Crew wages")and before<10 and r.cash>=10 then
A.contact(w,id,"Your payroll got them through a rough patch",{})
end
end
end
local function ready(w,S,id)
if(w.job and w.job.uid==id)or(w.event and(w.event.person==id or w.event.friend==id))
or(S.hostile and S.hostile(id))then return end
if S.guard and S.guard.active(id)==id then
if S.guard.condition(id)then return end
elseif S.stillHere and S.stillHere(id)then return end
local r=get(w,id)
if r and r.due and w.world>=r.due and not r.dead and not r.closed then return r end
end
local function paid(w,id,r,line,expense)
local nextRow=table.clone(r)
nextRow.due=nil nextRow.closed=true nextRow.repaid=true
nextRow.cash-=expense or 0
if not save(w,id,nextRow,line)then return false end
remove(w,id)
w.life.lastFavor=w.world
if w.life.favors then w.life.tryFavor=w.world+day end
A.contact(w,id,r.cause..". "..line,{})
return true
end
local function queue(w,S)
local d=w.life
if type(d)~="table" or not d.favors or#d.favors==0 or not A.enabled(w)
or(d.lastFavor and w.world-d.lastFavor<day)
or not S.enabled(w,"sites")then return end
return d.favors
end
function P.warning(w,C,S,attacker,defender,i)
local list=queue(w,S)
if not list or defender~=C.player or not S.enabled(w,"raids")then return end
for _=1,math.min(4,#list)do
local n=1+(w.life.cursorTip or 0)%#list
w.life.cursorTip=n
local id=list[n]
local r=ready(w,S,id)
if r and(not r.owner or r.owner==attacker)and paid(w,id,r,"Warned you about the raid on "..C.sites[i].label)then
return r.name
end
end
end
local function tip(w,C,S,id,r)
local i
for k,b in ipairs(w.bases)do
if(r.owner and b.owner~=r.owner and k~=r.site)or b.owner==C.player or b.owner=="Vacant"
or b.tasks or b.vacantUntil or b.head.fallen or b.head.due or b.head.uid==id
or(w.job and w.job.site==k)or(w.plan and w.plan.site==k)
or not S.mapKnown(w,k)or S.located(w,k)then continue end
if b.head.uid==w.seek then i=k break end
if not i or k==r.site then i=k end
end
if not i then return end
local b=w.bases[i]
local line="Identified "..b.head.name.." at "..C.sites[i].label
if paid(w,id,r,line)then
b.tipUid=b.head.uid
if w.seek==b.tipUid then w.seek=nil end
S.say(w,r.name,r.cause..". "..b.head.name.." runs "..C.sites[i].label..".")
return true
end
end
function P.tick(w,C,S)
local list=queue(w,S)
if not list or w.world<(w.life.tryFavor or 0)or w.war or w.claim or w.event then return end
local d=w.life
d.tryFavor=w.world+10800
local team=w.families[C.player]
local supplies=false
if team.supply<=94 and S.enabled(w,"income")then
for _,b in ipairs(w.bases)do
if b.owner==C.player and not b.tasks and not b.vacantUntil then supplies=true break end
end
end
for _=1,math.min(4,#list)do
local n=1+(d.cursorFavor or 0)%#list
d.cursorFavor=n
local id=list[n]
local r=ready(w,S,id)
if not r then continue end
if supplies and r.cash>=30 and paid(w,id,r,"Bought six supplies for your crew",18)then
team.supply+=6
S.say(w,r.name,r.cause..". They brought your crew 6 supplies.")
return
end
if tip(w,C,S,id,r)then return end
end
end
return P
end)()

local Vehicles=(function()
local loadModule=require
local A=Archive or loadModule("./archive")
local V={}
local zero=string.rep("\0",16)

function V.history(w,who,first,len)
return A.page(w,"vehicle",who,first,len or 4)
end
function V.unit(w,id,first,len)
return A.page(w,"vehicle",id and "unit."..id,first,len or 4)
end

local function issue(w,unit,model)
if not w.motorPool then w.motorPool={serial=0,slots={}}end
if unit and not unit.retired and unit.model==model then return unit end
local pool=w.motorPool
pool.serial+=1
return{id=tostring(pool.serial),model=model,runs=0}
end
local function note(w,m,kind,action)
local text=m.label.." / "..action
if m.place and m.place~="" then text..=" "..m.place end
if#text>68 then
local limit=65
while limit>0 and text:byte(limit+1)>=128 and text:byte(limit+1)<192 do limit-=1 end
text=text:sub(1,limit).."..."
end
local row={at=math.floor(w.world),kind=kind,id=m.id,place=m.place,uid=m.uid,text=text}
if m.id then A.append(w,"vehicle","unit."..m.id,row)end
if m.family then A.append(w,"vehicle",m.family,row)end
if m.uid then A.append(w,"vehicle",m.uid,row)end
end
local function board(w,r,unit,family,uid,place,role)
local row=A.vehicle(w,family or uid,unit.model,role,place,unit.id)or A.fleet(w,family or uid)
if not row or row.id~=unit.id then return end
local m={unit=unit,id=unit.id,label=row.label,family=family,uid=uid,place=place}
r.motor=m
return m
end

function V.model(w,owner,index,models)
local unit=w.motorPool and w.motorPool.slots[owner.."."..index]
if unit and A.enabled(w)then
local n=table.find(models,unit.model)
if n then return models[if unit.retired then n%#models+1 else n]end
end
return models[index]
end
function V.convoy(c,v,d,index,r)
local w=c.w
if not A.enabled(w)or r.motor then return end
local owner=v.attack.attacker
local key=owner.."."..index
local last=w.motorPool and w.motorPool.slots[key]
local unit=issue(w,last,r.model)
w.motorPool.slots[key]=unit
local role=if index==1 then "Lead car" else "Escort"
if not d.destination then
d.destination=if c.S.mapKnown and c.S.mapKnown(w,v.attack.site)then d.target.label else "an unknown site"
end
local m=board(w,r,unit,"family."..owner,nil,d.destination,role)
if not m then return end
unit.runs+=1
local route=role
if unit.runs>1 then
local count=", trip "..unit.runs
if index==1 and#m.label+#count+#m.place>53 then route="Lead" end
route..=count
end
note(w,m,"convoy",route.." to")
if index==1 then
d.recognition=(if unit.runs>1 then " Returning lead: " elseif last then " New lead: " else " Lead: ")..m.label.."."
end
end
function V.passenger(c,p)
local r=p.car
local m=r.motor
if not m or m.named or r.lost or p.out or p.done or m.unit.retired or not c.exists(r.car)then return end
local model=c.call("ENTITY::GET_ENTITY_MODEL","h->u64",r.car)
if type(model)~="string" or model:upper()~=m.unit.model:upper()
or c.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.car,p.seat)~=p.h then return end
m.named=true
local uid=p.identity.uid
A.vehicle(c.w,uid,m.unit.model,"Convoy passenger",m.place,m.id)
note(c.w,{id=m.id,uid=uid,label=m.label,place=m.place},"passenger","Passenger on the way to")
end
function V.hit(w,r)
local m=r.motor
if not m or m.hit then return end
m.hit=true
note(w,m,"hit","Hit en route to")
end

function V.contract(g,d)
local w,j=g.world,g.job
if not j or not j.uid or not A.enabled(w)or d.motor then return end
local unit=issue(w,j.motorUnit,d.model)
j.motorUnit=unit
local m=board(w,d,unit,nil,j.uid,g.hunt.label,"Assigned")
if m and unit.runs==0 then
unit.runs=1
note(w,m,"contract","Target aboard at")
end
end
function V.travel(w,d)
local m=d.motor
if not m or m.unit.moved then return end
m.unit.moved=true
note(w,m,"route",if d.air then "Flying over" elseif d.water then "Under way at" else "Driving near")
end

function V.lost(c,r,w)
local m=r.motor
if not m or m.unit.retired or not r.car or not c.exists(r.car)then return end
local model=c.call("ENTITY::GET_ENTITY_MODEL","h->u64",r.car)
if type(model)~="string" or model:upper()~=m.unit.model:upper()then return end
local dead=c.dead(r.car)
local rt=c.rt
if dead==true then
note(w,m,"wreck",if m.family then "Wrecked en route to" else "Wrecked near")
elseif dead==false and rt.car==r.car and rt.me and rt.me~=zero
and c.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.car,-1)==rt.me then
note(w,m,"taken",if m.family then "You took the wheel en route to" else "You took the wheel near")
else return end
m.unit.retired=true
rt.dirtyAt=math.min(rt.dirtyAt or math.huge,w.t+1)
end

function V.observe(w,uid,h,call,place,rt)
if not uid or not h or h==zero or not A.enabled(w)then return end
local car=call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",h,false)
if type(car)~="string" or#car~=16 or car==zero then return end
if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,-1)~=h then return end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",car)
if type(model)~="string" then return end
local g=rt and rt.visit
local d=g and g.ride
local m=d and d.motor
local id
if m and not m.unit.retired and d.car==car and m.uid==uid and g.lead==h
and m.unit.model:upper()==model:upper()then id=m.id end
local after=A.vehicle(w,uid,model,"Driving",place,id)
if after then
note(w,{id=id,label=after.label,uid=uid,place=place},"sighting","Driver seen near")
end
end
return V
end)()

local Lineage=(function()
local L={}
local store=Archive or require("./archive")
local motors=Vehicles or require("./vehicles")
local live=setmetatable({},{__mode="k"})
local function occupant(b)
return if b.owner=="Vacant" or not b.head or b.head.due then 0 else b.head.uid or 0
end
local function write(w,state,id,kind,site,who,other)
local a=state[id]
if not a then return end
a.peak=math.max(a.peak,a.count)
if kind=="lost" or kind=="out" then a.loss+=1 end
if kind=="gain" or kind=="first" or kind=="return" then a.gain+=1 end
store.append(w,"family",id,{at=math.floor(w.world),kind=kind,site=site,count=a.count,
peak=a.peak,gain=a.gain,loss=a.loss,other=other,uid=who and who.uid,name=who and who.name})
end
function L.bind(w,S,C)
live[w]=nil
if not store.enabled(w)then return end
local state={posts={}}
for _,id in ipairs(S.teams)do
state[id]={count=0,peak=0,gain=0,loss=0}
end
for i,b in ipairs(w.bases)do
if C.sites[i].retired then continue end
local a=state[b.owner]
if a then a.count+=1 end
state.posts[i]={owner=b.owner,uid=occupant(b),name=b.head and b.head.name}
end
for _,id in ipairs(S.teams)do
local rows=store.page(w,"family",id,0,1)
local prev=rows[1]
local a=state[id]
if prev then
a.peak=math.max(a.count,prev.peak or prev.count)
a.gain,a.loss=prev.gain or 0,prev.loss or 0
end
if not prev or prev.count~=a.count then
write(w,state,id,if prev then "recount" else "start",0)
end
end
live[w]=state
end
function L.promoted(w,i)
local state=live[w]
local b=w.bases[i]
if state and state.posts[i]and occupant(b)~=0 then
write(w,state,b.owner,"boss",i,b.head)
end
end
function L.changed(w,i,S)
local state=live[w]
local old=state and state.posts[i]
if not old then return end
local b=w.bases[i]
local id,uid=b.owner,occupant(b)
local a,z=state[old.owner],state[id]
if old.owner~=id then
if a then
a.count-=1
write(w,state,old.owner,if a.count==0 then "out" else "lost",i,nil,id)
end
if z then
z.count+=1
local kind=if z.count>1 then "gain" elseif z.peak>0 then "return" else "first"
write(w,state,id,kind,i,nil,old.owner)
end
elseif uid~=old.uid and z then
if uid==0 then write(w,state,id,"vacancy",i,old)
elseif S and S.rank(w,i)=="Boss" then L.promoted(w,i)
else write(w,state,id,"head",i,b.head)end
end
old.owner,old.uid,old.name=id,uid,b.head and b.head.name
end
function L.available(w)
return live[w]~=nil
end
local function describe(w,C,S,j,id,r)
if r.kind=="start" then return "First record","Began tracking this organization" end
if r.kind=="recount" then return "New count","Operations checked on loading the campaign" end
local b=w.bases[r.site]
local known=b and S.mapKnown(w,r.site)
local place=if known then C.sites[r.site].label else "Undiscovered site"
if r.kind=="head" or r.kind=="vacancy" or r.kind=="boss" then
local reveal=known and(id==C.player or(j and j.index and j.index[r.uid])
or(b.head and b.head.uid==r.uid and S.located(w,r.site)))
local who=if reveal and r.name then r.name.."  /  " else ""
return if r.kind=="boss" then "New boss" elseif r.kind=="head" then "New site leader" else "Post vacated",who..place
end
local gain=r.kind=="gain" or r.kind=="first" or r.kind=="return"
local other=r.other and r.other~="Vacant" and C.groups[r.other]
local side=if other and known then(if gain then " from " else " to ")..other.label else ""
local label=if r.kind=="out" then "Last site lost" elseif r.kind=="return" then "Comeback"
elseif r.kind=="first" then "First foothold" elseif gain then "Gained" else "Lost"
if gain and r.count>1 and r.count==r.peak then label="Gained  /  Peak territory" end
return label,place..side
end
function L.view(w,S,C,j,id,cursor)
local a=live[w]and live[w][id]
if not a then return end
local cars,n,k=motors.history(w,"family."..id,if cursor.cars then cursor.at else 0,if cursor.cars then 4 else 1)
local vehicle=cursor.cars and n>0
local rows,total,offset=cars,n,k
if not vehicle then rows,total,offset=store.page(w,"family",id,cursor.at,4)end
local v={rows={},at=offset,total=total,vehicles=n>0,cars=vehicle,
title=C.groups[id].label,summary=a.count..(if a.count==1 then " site now" else " sites now").."    /    Peak "..a.peak.."    /    "..a.gain.." gained    /    "..a.loss.." lost"}
for i,r in ipairs(rows)do
local kind,detail
if vehicle then kind,detail="Vehicle",r.text
else kind,detail=describe(w,C,S,j,id,r)end
v.rows[i]={age=S.city.age(w.world-r.at),kind=kind,text=detail,count=r.count}
end
v.range=(offset+1).."–"..(offset+#rows).." of "..total
return v
end
function L.move(c,d,delta,toggle)
if toggle and d.vehicles then c.cars=not d.cars c.at=0
else c.at=math.clamp(d.at+delta,0,math.max(0,d.total-4))end
end
return L
end)()

local Life=(function()
local duty=Duty or require("./duty")
local Life={}
local day=86400
local nobody=string.rep("\0",16)
local function data(w)
local d=w.life
if type(d)~="table" then d={}w.life=d end
if type(d.notes)~="string" or#d.notes>3200 then d.notes="" end
return d
end
local function keep(w,uid,text,site,subject)
if not uid or not text then return end
local d=data(w)
local id="~"..uid.."|"
local tail=d.notes:gsub(id.."[^~]*","")
local value=id..(site or 0).."|"..(subject or 0).."|"..text:gsub("[~|%c]"," ")..tail
local cut=value:find("~",3001,true)
if#value>3200 then cut=value:sub(1,3201):match(".*()~")end
d.notes=if cut then value:sub(1,cut-1)else value
end
function Life.note(w,uid)
local d=w.life
if type(d)~="table" or type(d.notes)~="string" or#d.notes>3200 or not uid then return end
local n,id,line=d.notes:match("~"..uid.."|(%d+)|([%dv]+)|([^~]+)")
if not n then return end
if d.signer==uid and not d.pact and line:sub(1,13)=="No new raids " then
return "The agreement ended when your crew took their site."
end
if id=="v" then
local b=w.bases[tonumber(n)]
if not b or not b.head or not b.head.due then return "That vacancy is no longer open." end
elseif id~="0" then
local b=w.bases[tonumber(n)]
if not b or not b.head or b.head.due or b.head.uid~=tonumber(id)then return "That officer has left the post." end
end
return line
end
function Life.intel(w,p,site,body,kind)
local b=site and w.bases[site]
if kind=="tip" or kind=="name" or kind=="memorial" then
keep(w,p.uid,body,site,if kind=="name" and b and b.head then(if b.head.due then "v" else b.head.uid)else nil)
end
end
local orders={"stand_cellphone_gangvibe","stand_wait","stand_checkmap","stand_inspect"}
local function distance(a,b)
return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
function Life.hunt(S,rt,party,call,exists,dead,pos,spots)
local H={}
local function alive(h)
return h and exists(h)and dead(h)==false and call("PED::IS_PED_INCAPACITATED","h->b",h)~=true
end
local function busy(h)
return call("PED::IS_PED_IN_COMBAT","h,h->b",h,nobody)==true
or call("PED::IS_PED_FLEEING","h->b",h)==true or call("PED::IS_PED_SHOOTING","h->b",h)==true
end
local function walk(h,p)
call("TASK::TASK_GO_TO_COORD_ANY_MEANS","h,v3,f32,h,b,u32,f32->",h,p.x,p.y,p.z,1,nobody,false,0,-1)
end
local function guards(g,fn)
local n=0
for _,a in ipairs(g.actors)do
if a.h~=g.lead and alive(a.h)and not busy(a.h)then n+=1 fn(a,n)end
end
end
local function idle(h,p)
party.npc.set_ambient_wander(h,{x=p.x,y=p.y,z=p.z,radius=2.2,min_length=1.2,time_between_walks=10})
end
local function pose(h,name,p,ms)
local f=party.npc.set_scenario
if f then
local ok,started=pcall(f,h,name,{duration_ms=ms,keep_blocking=true})
if ok and started then return true end
end
idle(h,p)
end
local function accompany(g,a,n)
local l=g.life
if not l.along or l.along==a.h then
call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,g.lead,95000,2.2+n*.8,1.2)
end
end
local function move(g,p,t)
local l=g.life
l.walking,l.last,l.checkAt,l.sitAt,l.since=p,g.center,t+9,nil,t
l.tracked,l.observed,l.missed=0,nil,0
walk(g.lead,p)
guards(g,function(a,n)accompany(g,a,n)end)
end
local function pause(g,p,t)
local l=g.life
l.walking=nil
l.untilTime=t+(if l.quiet then 120 else 28+(g.hunt.seed%11)+l.stop*2)
if g.plan and not l.quiet then
local stop=g.plan.stops[l.stop]
l.untilTime=t+stop[3]
l.alternate=false
l.sitAt=t+1.6
pose(g.lead,stop[4],p,stop[3]*1000)
elseif p==g.anchor and not p.interior then
call("TASK::TASK_USE_NEAREST_SCENARIO_TO_COORD","h,v3,f32,i32,b,b,b,b->",g.lead,p.x,p.y,p.z,6,30000,false,false,false,false)
l.sitAt=t+6
else
pose(g.lead,orders[1+(g.hunt.seed+l.stop)%#orders],p,math.floor(1000*(l.untilTime-t)))
end
end
local function circuit(g,l)
local h,a=g.hunt,g.anchor
if a.interior then return end
local index=1+(l.stop+l.tries)%#g.plan.stops
local stop=g.plan.stops[index]
l.tries+=1
local x,y=h.x+stop[1],h.y+stop[2]
local p=party.walkable(x,y,a.z,nil,"roam")or party.walkable(x,y,a.z,nil,"mesh")
if p and not p.interior and math.abs(p.z-a.z)<2.75 and distance(p,g.center)>6
and distance(p,rt)>8 and(p.x-h.x)^2+(p.y-h.y)^2<(h.radius-8)^2
and call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)==false
and(not party.routeClear or party.routeClear(p))then
l.stop=index
return p
end
end
local function probe(g,l,quiet)
local a,h=g.anchor,g.hunt
if a.interior then return end
local r=if quiet then 46 else({22,38,29})[l.stop]
local start=if quiet then math.atan2(a.y-rt.y,a.x-rt.x)else h.seed*.41421*6.283+l.stop*2.1
local theta=start+({0,.7,-.7,1.45,-1.45,3.1})[l.tries+1]
l.tries+=1
local p=party.walkable(a.x+r*math.cos(theta),a.y+r*math.sin(theta),a.z,nil,"roam")
if p and not p.interior and math.abs(p.z-a.z)<2.75 and distance(p,a)>r*.55
and distance(p,g.center)>10 and distance(p,rt)>10
and(p.x-h.x)^2+(p.y-h.y)^2<(h.radius-8)^2
and call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)==false
and(not g.plan or not party.routeClear or party.routeClear(p))then return p end
end
local function journey(g,w,l,visible)
local t=w.t
if l.walking then
local p=l.walking
if distance(p,g.center)<=3 then
if l.lure then l.quiet=true
elseif not l.returning and not g.hunt.tailed and visible and l.observed and l.tracked>=1 then
l.stops+=1
if l.stops>=2 then
g.hunt.tailed=true rt.dirtyAt=w.t
keep(w,g.job.uid,"Followed their routine without being noticed.")
S.say(w,"Following",g.job.name.." knows this route. Watch for a chance to draw them away.")
end
end
l.returning,l.observed=nil,nil
pause(g,p,t)
elseif t>=l.checkAt then
if distance(g.center,l.last)<2 or t-l.since>100 then
if l.lure then S.say(w,"Following","The route is blocked. Try again after they settle.")end
l.walking,l.lure,l.quiet,l.along,l.observed=nil,nil,nil,nil,nil
if g.plan then pause(g,g.center,t)
else l.untilTime=t+30 idle(g.lead,g.center)end
else l.last,l.checkAt=g.center,t+9 end
end
return
end
if l.sitAt and t>=l.sitAt then
l.sitAt=nil
if call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",g.lead,false)~=true then
if g.plan and not l.quiet then
if l.alternate then l.untilTime=t
else
l.alternate,l.sitAt=true,t+1.6
pose(g.lead,g.plan.stops[l.stop][5],g.center,math.max(1000,math.floor(1000*(l.untilTime-t))))
end
else pose(g.lead,orders[1+g.hunt.seed%#orders],g.center,26000)end
end
end
if l.quiet then
if t>=l.untilTime then
l.quiet,l.along,l.lure,l.returning,l.stop=nil,nil,nil,true,1
move(g,g.anchor,t)
end
return
end
if(not g.plan and not g.hunt.found)or(t<l.untilTime and not l.request)then return end
local p
if g.plan and not l.request and l.tries<3 then p=circuit(g,l)
elseif l.stop==4 and not l.request then p=g.anchor
else p=probe(g,l,l.request)end
if not p and l.tries<6 and not g.anchor.interior then return end
l.tries=0
if not p then
if l.request then S.say(w,"Following","No quiet route nearby. Try again after they move.")end
l.request,l.stays,l.untilTime=nil,true,t+30
if g.plan then
l.stop=l.stop%#g.plan.stops+1
pause(g,g.center,t)
return
end
pose(g.lead,orders[1+(math.floor(t/30)+g.hunt.seed)%#orders],g.center,30000)
return
end
l.stays=nil
if l.request then
l.lure,l.along,l.request=true,false,nil
guards(g,function(a,n)
if n==1 then l.along=a.h
else
local x,y,z=pos(a.h)
if z then pose(a.h,"stand_guard_unarmed",{x=x,y=y,z=z},180000)end
end
end)
elseif not g.plan then l.stop=l.stop%4+1 end
move(g,p,t)
end
local function warn(g,w,l,event)
local h,d=g.lead,math.huge
guards(g,function(a)
local x,y,z=pos(a.h)
if not z then return end
local r=distance({x=x,y=y,z=z},rt)
if r<d then h,d=a.h,r end
end)
if event=="step" and h~=g.lead then
call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",h,rt.me,3500,3,1.1)
elseif event=="calm" then
guards(g,function(a,n)accompany(g,a,n)end)
else
if h~=g.lead or not l.walking then
call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",h,rt.x,rt.y,rt.z,2500)
end
if event=="warn" then S.say(w,if h==g.lead then g.job.name else "Security","That's close enough. Back off.")end
end
end
function H.tick(g,w,dt,open,sight)
if g.riding or g.aboard then g.life=nil return end
if open or g.ended or g.alert or not g.ready or not g.anchor or not g.center or not party.walkable then return end
local l=g.life
if not l and not S.enabled(w,"routines")then return end
if l then
l.dt+=dt
if l.dt<.25 then return end
dt=math.min(.5,l.dt)l.dt=0
end
if not alive(g.lead)or busy(g.lead)then g.life=nil return end
if not S.enabled(w,"routines")then
if l then
idle(g.lead,g.center)
l.along=nil
guards(g,function(a,n)accompany(g,a,n)end)
g.life=nil
end
return
end
if not l then
l={stop=g.firstStop or 1,dt=0,tries=0,stops=0,level=0,stage=0}
g.life=l
pause(g,g.anchor,w.t)
return
end
local d=distance(rt,g.center)
local visible=false
l.here=d<=60 and g.hunt.found
if not l.here then
if l.stage~=0 then warn(g,w,l,"calm")end
l.stops,l.stage,l.level,l.close,l.observed,l.request=0,0,0,nil,nil,nil
else
local seen=sight or(d<30 and spots(g.lead,30))
local up=(if d<12 then .05 else 0)+(if seen then .07 else 0)
if d<25 and(call("ENTITY::GET_ENTITY_SPEED","h->f32",rt.me)or 0)>3.2 then up+=.05 end
if seen and call("WEAPON::IS_PED_ARMED","h,i32->b",rt.me,4)==true then up+=.25 end
l.level=math.clamp(l.level+dt*(if up>0 then up else -.045),0,1)
if l.stage==3 then
l.close=if d<8 then(l.close or 0)+dt else 0
if l.close>=12 then g.alert=true return end
end
if l.level>=1 and l.stage<3 then l.stage=3 warn(g,w,l,"warn")
elseif l.level>=.72 and l.stage<2 then l.stage=2 warn(g,w,l,"step")
elseif l.level>=.38 and l.stage<1 then l.stage=1 warn(g,w,l,"look")
elseif l.level<.3 and l.stage>0 then l.stage=0 l.close=nil warn(g,w,l,"calm")end
visible=up==0 and l.stage<2 and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,g.lead,true,false)==true
l.clear=visible
if l.request and(not visible or rt.car)then l.request=nil l.tries=0 end
if l.walking then
if up>0 then l.observed=false
elseif visible then
l.missed=0
l.tracked+=dt
if l.observed==nil then l.observed=true end
else
l.missed+=dt
if l.missed>2 then l.tracked=0 end
end
end
end
journey(g,w,l,visible)
end
local function eligible(g)
local l=g and g.life
return l and l.here and not g.riding and not g.ended and not g.alert and l
end
function H.can(g,w)
local l=eligible(g)
return l and l.clear and g.job==w.job and g.hunt.tailed and l.stage==0 and not l.walking
and not l.request and not l.lure and not g.anchor.interior and not rt.car and S.enabled(w,"routines")
end
function H.lure(g,w)
if not H.can(g,w)or not alive(g.lead)or busy(g.lead)or distance(rt,g.center)>60 then return false end
g.life.request=true g.life.tries=0
return true
end
function H.status(g)
if g and(g.seated or g.aboard)and g.plan and g.hunt.found and not g.alert and not g.ended then
return if g.plan.mode=="heli" then "Airborne" elseif g.plan.mode=="boat" or g.plan.mode=="airboat" then "On the water" else "On the road"
end
local l=eligible(g)
if not l then return end
if l.stage==3 then return "Back off before they attack." end
if l.stage>0 then return "Suspicion "..math.floor(100*l.level).."%   /   Drop back" end
if l.quiet then return "Waiting   /   "..math.max(0,math.ceil(l.untilTime-g.world.t)).."s" end
if l.lure then return "Heading to a quiet spot" end
if l.request then return "Checking the route" end
if g.anchor.interior or l.stays then return "Staying put" end
if g.hunt.tailed then
if l.walking then return "Routine known   /   Wait for the next stop" end
if not l.clear then return "Keep them in sight without being spotted." end
if rt.car then return "Approach on foot." end
return
end
return "Follow unseen   /   "..l.stops.." of 2 stops"
end
return H
end

local function A(line,topic)return{line,act="tell",topic=topic,to="told"}end
local function L(line,lead,to)return{line,lead=lead,to=to}end
local bye={"I'll leave you to it.",act="leave"}
local truce={"Your people and me. Can we leave it here?",act="truce",note="Personal truce",to="agreed"}
local list={}
local function add(id,nodes)list[id]={id=id,nodes=nodes}end
local function calm(trait,open,ask,told,agreed,extra)
local nodes={
open={say=open,ask={{ask[1],to="ask"},truce,{ask[2],to="cold"},bye}},
ask={say=ask[3],ask={A("Is something planned?","orders"),A("Where would I find {officer}?","locate"),
A("Which place has nobody in charge?","successor"),truce,bye}},
cold={say=ask[4],ask={{"Fair enough.",act="leave"},{"Then remember me.",act="enemy",note="They'll hold a grudge"}}},
told={say="{tip} "..told,ask={truce,{"I was never here.",act="leave"}}},
agreed={say=agreed,ask={{"Good. Look after yourself.",act="leave"}}},
}
if extra then extra(nodes)end
add("calm"..trait,nodes)
end
calm("Cautious","I don't want any trouble. I'm on a break. Is that all right? Am I allowed a break?",
{"Take your time. I've a question.","Break's over.","If it's a quick one. And if you keep your voice down, and smile, like we're cousins.","Okay. I'm going. I'm walking slowly, so you can see me doing it."},
"Now laugh, like I said something funny.","A truce. Yes. Can I tell people, or is it the quiet kind?")
calm("Loyal","I know who you are. My people know I'm here. That's not a threat, it's just true.",
{"I respect that. Can I ask you something?","Your people aren't much.","You can ask. If it hurts my people I won't say it. If it saves one of them, I might.","You'd say that about somebody's family? I'll remember it. I remember everything about them."},
"I told you so there's less blood. That's the only reason.","You and me, then. I'll put my name to it. That's worth more than you think.")
calm("Bold","You walked right up to me. Nobody walks right up to me. I like it. What do you want?",
{"Something you know.","I wanted a closer look. Not much.","Straight question gets a straight answer. One. I've got a reputation.","Ha! Say it louder, there's people who missed it. I'll see you again."},
"Tell them I said it. No, don't. No, tell them.","Deal. Shake. Harder than that. Good.")
calm("Hotheaded","What? What are you looking at? Is it my jacket? Because I'll take it off and we'll see.",
{"It's a good jacket. Can I ask you something?","It's a bad jacket.","It is a good jacket. My girl picked it. Okay. Ask, before I get annoyed again.","I knew it. I KNEW it was the jacket. You're on my list. I've got an actual list."},
"Why'd I tell you that? You're easy to talk to. It's annoying.","Fine. Truce. But if you say anything about the jacket, it's off.")
calm("Resourceful","I've been working out what you'd ask me since you crossed the road. I've got it down to three.",
{"Then you'll have an answer ready.","Guess again.","I have. I'll give you one free, so you'll come back when it isn't.","Then I was wrong. I don't like being wrong. I'll be sure to be right next time."},
"That one's free. Next time bring something I don't know.","That was my first guess, you know. I had it ready. Truce.")
add("past",{
open={say="You. I still sleep on the one side because of you. I've thought about what I'd say, and now it's gone.",ask={
{"Say it badly, then.",to="badly"},{"It was the job.",to="job"},{"I could finish it.",to="threat"},bye}},
badly={say="You looked at me after. Everybody else just runs. I couldn't work out if that was better or worse.",ask={
{"I'm sorry it was you.",act="truce",note="Personal truce",to="over"},{"It was worse.",to="job"}}},
job={say="It was my job, too. I was meant to stand by a door. That's all I'd done, that day. I'd stood by a door.",ask={
{"Then let's both be done with it.",act="truce",note="Personal truce",to="over"},

{"Find another door.",act="enemy",note="They'll hold a grudge"}}},
threat={say="There it is. I wondered if I'd be scared. I'm mostly tired. You go first, or walk away.",ask={
{"I'm walking.",act="truce",note="Personal truce",to="over"},{"Another day.",act="enemy",note="They'll hold a grudge"}}},
over={say="Okay. That's it, then. I had a whole speech. It had a part about my mother.",ask={{"Tell her it's finished.",act="leave"}}},
})
add("friend",{
open={say="Look who it is. I told them you'd walk past and not shoot anybody, and they bet me. So thank you. I'm up forty dollars.",ask={
{"What are people saying?",to="ask"},{"Spend it on something stupid.",act="leave"}}},
ask={say="For you? I'll say what I heard, and you'll say you heard it from a waiter.",ask={
A("Is something planned?","orders"),A("Where would I find {officer}?","locate"),A("Which place has nobody in charge?","successor"),
{"Just how you are.",to="fine"}}},
fine={say="Nobody asks that. I'm all right. My feet hurt. You go on, you're ruining my reputation.",ask={bye}},
told={say="{tip} That was the waiter, remember.",ask={{"Good waiter.",act="leave"}}},
})
add("crewCautious",{
open={say="Can I say something, and you don't turn around? My landlord changed the locks. I've been sleeping at the site. I check the doors anyway, so.",ask={

{"Then the site's yours. Pick a room.",act="trust",note="They'll trust you more",to="room"},
{"Sort it out on your own time.",act="leave"}}},
room={say="The one with no windows. Thank you. That sounds sad. It isn't, I'd love that one.",ask={{"It's yours.",act="leave"}}},
})
add("crewLoyal",{
open={say="My nephew asked me for a job. With us. He's sixteen, and he's got my walk. I said I'd ask you. I want you to say no.",ask={
{"No. Tell him it came from me.",act="trust",note="They'll trust you more",to="no"},

{"We could use him.",to="use"}}},
no={say="He'll hate you for a year. I'll love you for it longer than that.",ask={{"I can live with a year.",act="leave"}}},
use={say="I hear you. I'll tell him you're full up. I've never lied to you before, so I'm saying it out loud.",ask={{"You're right. We're full.",act="trust",note="They'll trust you more"},{"Fine.",act="leave"}}},
})
add("crewBold",{
open={say="So I bet a guy I could eat eleven eggs. Then I bet him everything else. I'm telling you before he does, he's got a loud voice.",ask={
{"How many did you eat?",to="ten"},

{"You'll work it off.",act="leave"}}},
ten={say="Ten. TEN. It was the tenth that got me, it looked at me. I owe him two hundred and an apology to his cat.",ask={

{"I'd have bet on you.",act="trust",note="They'll trust you more"},
{"Go and say sorry to the cat.",act="leave"}}},
})
add("crewHotheaded",{
open={say="I hit a guy. It was before work, so it doesn't count. He parked across my mom's drive. Now he's got a lawyer. For a NOSE.",ask={
{"How's your mom?",to="mom"},

{"That one's yours.",act="leave"}}},
mom={say="She made him soup. After! She's standing there with the soup, looking at me. I'd rather have the lawyer.",ask={
{"Do what she'd do. Take him some.",act="trust",note="They'll trust you more",to="soup"},

{"She's right, you know.",act="leave"}}},
soup={say="Soup. To HIM. ...Okay. But I'm not blowing on it for him.",ask={{"That'd be going too far.",act="leave"}}},
})
add("crewResourceful",{
open={say="I've been offered another job. Same work, other side, better boots. I thought you'd want to hear it before I decided not to.",ask={
{"Why aren't you taking it?",to="why"},

{"Then go.",to="go"}}},
why={say="They asked me what I'd do for them. You've never asked. You just stand in front of me when it's loud. I noticed that. I notice things.",ask={
{"I'll keep standing there.",act="trust",note="They'll trust you more"},{"Don't make it a speech.",act="leave"}}},
go={say="No. I already said no, I just wanted to see your face. It moved. A little bit, on the left.",ask={
{"It's an old injury.",act="leave"},{"I'm glad you stayed.",act="trust",note="They'll trust you more"}}},
})
add("leak1",{
open={say="Can I ask you something odd? Before we go anywhere, my phone rings. No voice. Then we get there, and they're ready for us.",ask={
L("How long before?","leak","hour"),

{"You think it's one of us.",to="us"}}},
hour={say="An hour. Every time. I started writing it down. I haven't shown anybody but you, because I don't know who I'd be showing.",ask={{"Keep writing. Tell nobody.",act="leave",note="Give it a day"}}},
us={say="I think it's somebody who knows what time we eat. That's a short list, and I like everyone on it.",ask={
L("When does the phone ring?","leak","hour"),{"Leave it with me.",act="leave"}}},
})
add("leak2",{
open={say="I did something. I told each of them a different hour. Ice man, laundry, the kid with the food. One of them was wrong in the right way.",ask={
L("Which hour came back?","leaktwo","kid"),{"You should have asked me first.",to="asked"}}},
asked={say="Then you'd have been on the list. You were on it. I took you off yesterday. I'm sorry, I was being thorough.",ask={
L("Good. So who was it?","leaktwo","kid")}},
kid={say="The food. The kid only carries it, though. Somebody asks him what we ordered, and for how many, and when. He thinks it's a survey.",ask={
{"Who asks him?",to="who"}}},
who={say="I know the voice he described. I know it really well. Give me a day before I say it. If I say it, it's true.",ask={{"One day.",act="leave",note="Give it a day"}}},
})
add("leak3",{
open={say="It's my brother. He owes the wrong people. An office bought the debt, and all they want is when we eat. He cried. He's never cried in front of me.",ask={
{"What do you want to do?",to="want"},{"What did they pay him?",to="cash"}}},
want={say="I want you to be angry, so I can be the other thing. He's my little brother. I taught him to swim. I'd take him to my aunt's, tonight.",ask={
L("Take him. Tonight. We never knew.","leakend","aunt"),{"And the money he took?",to="cash"}}},
cash={say="Five hundred. He hasn't spent it. It's in a sock. He kept the sock where he could see it.",ask={
L("Take him to your aunt's. Keep the sock.","leakend","aunt"),
{"He owes you an apology, not a debt.",lead="leakend",to="aunt"}}},
aunt={say="I'll drive him. I'll be back by morning. I'll be back every morning, boss, for as long as you want me.",ask={
{"Drive carefully.",act="trust",note="They'll trust you more"}}},
})
add("out1",{
open={say="Don't look at me. Look at the wall. My boss hasn't slept since spring. Last night, over dinner, there was a question: what would it take to stop?",ask={
L("Stop what?","out","stop"),{"Why tell me?",to="me"},{"Tell your boss to ask me.",to="me"}}},
me={say="Because you're the only one who hasn't got a cousin in it. And because I'm the one who drives the boss home, and I'm tired of the radio being off.",ask={
L("Stop the raids, you mean?","out","stop")}},
stop={say="All of it. The corners, the funerals. If it gets out that I said this, I'm the next funeral. Let me take it back to the boss. Give it a day.",ask={
{"Take it back. I'll listen.",act="leave",note="Give it a day"}}},
})
add("out2",{
open={say="I asked. You've got two questions to answer. Would you leave our dead alone? And would you come if we called? I'm to bring back exactly what you say.",ask={
L("I've never bothered the dead.","outtwo","dead"),L("Depends who's calling.","outtwo","call"),{"What do I get?",to="get"}}},
get={say="We stop coming for your places. All of us. You'd get a night's sleep. The boss said to say it like that: a night's sleep.",ask={
L("Then the answer's yes to both.","outtwo","dead")}},
dead={say="I'll say it in your voice. I've been practicing it. Tomorrow, or the day after. Find one of us standing around. It might be me.",ask={{"I'll look for you.",act="leave",note="Give it a day"}}},
call={say="Ha. The boss will like that. That's almost word for word what the boss would say. Find one of us tomorrow. It might be me.",ask={{"I'll look for you.",act="leave",note="Give it a day"}}},
})
add("out3",{
open={say="It's yes. If you'll say yes. {gang} won't plan new raids on you. If you take one of our places, it's over, and nobody will ever ask twice. That's all of it.",ask={
{"Then it's yes.",lead="outend",act="pact",note="Stops new raids on you",to="yes"},
{"Why should I believe you?",to="why"},
{"No. I'm not finished with you.",lead="outend",act="enemy",note="They'll hold a grudge",to="no"}}},
why={say="You shouldn't. But the boss slept last night. I heard the snoring from the car. Nobody can fake that.",ask={
{"Then it's yes.",lead="outend",act="pact",note="No more raids from them",to="yes"},
{"Snoring's not enough.",lead="outend",act="enemy",note="They'll hold a grudge",to="no"}}},
yes={say="I'm going to turn the radio on, driving home. I don't even care what's playing.",ask={{"Turn it up.",act="leave"}}},
no={say="Then I'll leave it off. You know, I'd told my mother. I shouldn't have told her.",ask={{"No. You shouldn't.",act="leave"}}},
})


local story={
leak={1,"The phone rings an hour before every raid. Ask this guard again in a day."},
leaktwo={2,"Someone is checking the crew's food orders. Ask this guard tomorrow."},
leakend={3,"The guard's brother sold the schedule to work off a debt. He's leaving town."},
out={1,"Their boss wants the war to stop. Speak to this family again in a day."},
outtwo={2,"The family is weighing your answer. Meet a member of this family tomorrow."},
outend={3,"You declined the family's offer of peace."},
}
local idleGroups={Hangout=true,Tip=true,Survivor=true,Reunion=true}
local function stage(n)
return if type(n)=="number" and n>0 and n<=3 and n%1==0 then n else 0
end
local function after(d,key,now)
return type(d[key])~="number" or d[key]>now or now-d[key]>=day
end
local function guardScene(S,w,p)
local d=if type(w.life)=="table" then w.life else{}
if(p.trust or 1)<2 or not after(d,"guardAt",w.world)then return end
local step=stage(d.hours)
if step<3 then
if step>0 and d.witness~=p.uid then
if d.witness and S.crew.find(w,d.witness)then return end
step=0
end
return list["leak"..(step+1)]
end
if type(d.done)=="string" and d.done:find("|"..p.uid.."|",1,true)then return end
return list["crew"..tostring(p.trait)]or list.crewCautious
end
local function streetScene(S,w,p,owner,memory)
local d=if type(w.life)=="table" then w.life else{}
local bond=memory.status(p.uid)
if not bond and((p.grudge or 0)>0 or p.hurtAt or p.motive)then return list.past end
local step=stage(d.offer)
if step<3 and(w.rep or 0)>=5 and S.enabled(w,"raids")and#S.land(w,owner)>0 then
if step>0 and(not w.families[d.family]or#S.land(w,d.family)==0)then step=0 end
if step==0 or(d.family==owner and after(d,"sentAt",w.world))then
return list["out"..(step+1)]
end
end
if bond then return list.friend end
return list["calm"..tostring(p.trait)]or list.calmCautious
end
function Life.talk(C,S,w,rt,call,exists,dead,pos,norm,memory)
local D={}
local function safe(a,reach)
if not a or not a.identity or not a.identity.uid or a.identity.fallen or a.needsAid or a.aidCheck
or a.down or a.against or a.fought or not exists(a.h)or dead(a.h)~=false then return end
local x,y,z=pos(a.h)
local u,v,q=pos(rt.me)
if not q or not z or(x-u)^2+(y-v)^2+(z-q)^2>reach^2 then return end
local model=norm(call("ENTITY::GET_ENTITY_MODEL","h->u64",a.h))
if model=="" or(a.model and norm(a.model)~=model)then return end
if call("PED::IS_PED_INCAPACITATED","h->b",a.h)~=false
or call("PED::IS_PED_IN_COMBAT","h,h->b",a.h,nobody)~=false
or call("PED::IS_PED_FLEEING","h->b",a.h)==true
or call("PED::IS_PED_SHOOTING","h->b",a.h)==true
or call("PED::IS_PED_SHOOTING","h->b",rt.me)==true
or call("PED::IS_PED_IN_COMBAT","h,h->b",rt.me,nobody)==true
or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,a.h,true,false)~=true then return end
return model,(x-u)^2+(y-v)^2+(z-q)^2
end
local function street()
local e,v=w.event,rt.visit
if not e or not e.approached or e.rival or e.scout or e.job or e.field or e.chatted or not w.families[e.owner]
or not S.enabled(w,"street")or not S.live(w,e)then return end
if not idleGroups[e.kind]and not(e.kind=="Meeting" and(v or rt.enc or{}).heard)then return end
local a
if v and v.e==e and not v.broken and not v.settled then
for _,actor in ipairs(v.actors)do if actor.h==v.lead then a=actor break end end
elseif rt.enc and not v then a=rt.enc end
if a and a.owner==e.owner and a.identity and a.identity.uid==e.person then return a,e end
end
local function who()
if rt.car or rt.homeUse or(rt.scene and rt.scene.battle)or not S.enabled(w,"questions")then return end
local a,e=street()
local model=a and safe(a,3.5)
if model then return a,model,streetScene(S,w,a.identity,a.owner,memory),e end
local best,range,script
for i=1,2 do
a=duty.at(rt,i)
if not a or not a.identity or a.owner~=C.player or S.crew.find(w,a.identity.uid)~=a.identity then continue end
local scene=guardScene(S,w,a.identity)
if scene then
local key,distance=safe(a,2.5)
if key and(not range or distance<range)then
best,model,range,script=a,key,distance,scene
end
end
end
if best then return best,model,script end
end
function D.near()
local a=who()
if a then return "Talk to "..S.displayName(a.identity)end
end
local function show(t,id)
local node=t.scene.nodes[id]
t.prompt=node.say:gsub("{gang}",function()return t.group end):gsub("{tip}",function()return t.tip end)
t.items={}t.row=1
for _,item in ipairs(node.ask)do
local row=table.clone(item)
if row.topic=="locate" then row[1]="Who runs one of your places?" end
if row.act=="leave" then row.leave=true end
if row.act=="trust" and(t.actor.identity.trust or 1)>=5 then row.note="Already trusted" end
if row.act=="trust" and not S.enabled(w,"income")then row.note="Trust gains paused" end
table.insert(t.items,row)
end
end
function D.begin()
local a,model,scene,e=who()
if not a or not scene then return end
local p=a.identity
local t={chat=true,actor=a,h=a.h,uid=p.uid,owner=a.owner,site=if e then e.site else 0,scene=scene,event=e,
model=model,name=S.displayName(p),group=C.groups[a.owner].label,rank=if e then a.post or "Member" else "Bodyguard",
trait=p.trait or "Cautious",chances={}}
show(t,"open")
return t
end
function D.valid(t)
if rt.car or rt.homeUse or not S.enabled(w,"questions")or(rt.scene and rt.scene.battle)then return false end
local a=t.actor
if not a or a.h~=t.h or a.owner~=t.owner or not a.identity or a.identity.uid~=t.uid or safe(a,4)~=t.model then return false end
if not t.event then return duty.member(rt,a)and S.crew.find(w,t.uid)==a.identity end
local e=t.event
if e~=w.event or e.person~=t.uid or e.owner~=t.owner or not S.enabled(w,"street")or not S.live(w,e)then return false end
local v=rt.visit
if not((rt.enc==a and not v)or(v and v.e==e and a.h==v.lead and not v.broken and table.find(v.actors,a)))then return false end
if e.ends then e.ends=math.max(e.ends,w.t+10)end
if v and v.leaveAt then v.leaveAt=math.max(v.leaveAt,w.t+5)end
return true
end
local function clue(t,topic)
if not S.enabled(w,"sites")then return end
local id=t.owner
if topic=="locate" then
local i=S.findLead(w,id,t.uid)
if not i then return end
local b=w.bases[i]
local text=S.displayName(b.head).." runs "..C.sites[i].label.."."
b.tipUid=b.head.uid
if w.seek==b.head.uid then w.seek=nil end
memory.lead(t.actor.identity,i,true)
keep(w,t.uid,text,i,b.head.uid)
return text,"Officer marked on Map"
elseif topic=="orders" then
local e=w.war or w.plan
if e and S.enabled(w,"wars")and(e.attacker==id or w.bases[e.site].owner==id)and S.mapKnown(w,e.site)then
local text=C.groups[e.attacker].label.." are moving on "..C.sites[e.site].label.." "..(if w.war then "now." else "at "..S.raidTime(w)..".")
keep(w,t.uid,text)
return text,"Raid report saved"
end
elseif topic=="successor" then
for i,b in ipairs(w.bases)do
if b.owner==id and b.head.due and not b.tasks and S.mapKnown(w,i)then
local text=C.sites[i].label.." has nobody in charge."
keep(w,t.uid,text,i,"v")
return text,"Vacancy reported"
end
end
end
end
function D.reply(t)
if not D.valid(t)then return end
local row=t.items[t.row]
if not row or row.leave then return end
local p,a=t.actor.identity,row.act
local d=data(w)
if a=="tell" then
local text,label=clue(t,row.topic)
if not text then t.prompt="I don't have anything new on that. What else?" return end
t.tip,t.revealed=text,label.."   /   People"
elseif a=="truce" then
memory.peace(p,false)
t.revealed=memory.status(t.uid)or "Truce"
elseif a=="enemy" then
memory.offend(p,t.site)
t.revealed="They'll remember this."
elseif a=="trust" then
if S.enabled(w,"income")and(p.trust or 1)<5 then
p.trust=(p.trust or 1)+1
if p.trust==5 then p.trustProgress=nil end
if p.trust>=3 and not p.nickname and S.trusted then S.trusted(p,true)end
end
t.revealed="Trust   "..p.trust.." / 5"
elseif a=="pact" then
if not S.enabled(w,"raids")then return end
d.pact,d.signer=t.owner,t.uid
t.revealed="No new raids   /   Existing orders still stand"
end
if row.lead then
local fact=story[row.lead]
if t.event then d.offer,d.family,d.sentAt=fact[1],t.owner,w.world
else d.hours,d.witness=fact[1],p.uid end
local body=if a=="pact" then "No new raids from "..t.group.." unless you take one of their sites." else fact[2]
keep(w,t.uid,body)
t.revealed=t.revealed or "Lead saved in People"
end
if a or row.lead then
if t.event then
t.event.chatted=true
if rt.visit and(a=="truce" or a=="enemy")then rt.visit.settled=true end
else
d.guardAt=w.world
if t.scene.id:sub(1,4)=="crew" then
d.done="|"..p.uid.."|"..(if type(d.done)=="string" then d.done:sub(1,500)else "")
end
end
rt.dirtyAt=w.t
end
if row.to then show(t,row.to)
else
t.prompt=t.revealed or "See you around."
t.revealed=nil
t.items={{"Leave",leave=true}}t.row=1
end
end
return D
end
return Life
end)()

local Tactics=(function()
local T={delay=6}
local rest=2*86400
function T.valid(w)
for _,f in pairs(w.families)do
if type(f)~="table" then return false end
if f.alert~=nil or f.alertAt~=nil then
if type(f.alert)~="number" or f.alert%1~=0 or f.alert<1 or f.alert>3
or type(f.alertAt)~="number" or not(f.alertAt>=0 and f.alertAt<=w.world)then return false end
end
end
local a=w.war
if a then
local extra=a.extra
if extra~=nil and(type(extra)~="number" or extra%1~=0 or extra<1 or extra>3 or a.attacker~="Crew")then return false end
if a.posts~=nil and(type(a.posts)~="number" or a.posts%1~=0 or a.posts<3 or a.posts>6+(extra or 0))then return false end
end
return true
end
function T.alert(w,id)
local f=w.families[id]
if not f or not f.alert then return 0 end
return math.max(0,f.alert-math.floor(math.max(0,w.world-f.alertAt)/rest))
end
function T.raise(w,id,S)
local f=w.families[id]
if not f or id=="Crew" then return end
if type(w.life)=="table" and w.life.pact==id then
w.life.pact=nil
S.say(w,"Crew","The no-raid agreement ended when you took their site.")
end
f.alert,f.alertAt=math.min(3,T.alert(w,id)+1),w.world
end
function T.truce(w,id,owner)
return owner=="Crew" and type(w.life)=="table" and w.life.pact==id
end
function T.fortify(w,a)
if a.attacker~="Crew" then return end
local n=T.alert(w,w.bases[a.site].owner)
a.extra=if n>0 then n else nil
end

local function ready(w,p)
local b=p and w.bases[p.site]
return b and b.owner=="Crew" and b.head.uid==p.uid and not b.head.due and not b.vacantUntil
and p.attacker~="Crew" and type(p.at)=="number" and p.at>(w.lastCalendar or w.world)
end
function T.source(w,C,S,x,y,available)
local p=w.plan
if not ready(w,p)or p.scouted or not S.enabled(w,"raids")or S.crew.protected(w,p.site)
or(w.job and w.job.active)then return end
local site=C.sites[p.site]
if not site or site.retired or(x-site.x)^2+(y-site.y)^2>800^2 then return end
local best,range
for i,b in ipairs(w.bases)do
if b.owner==p.attacker and available(i,b)then
local s=C.sites[i]
local d=(x-s.x)^2+(y-s.y)^2
if not best or range>d then best,range=i,d end
end
end
return best
end
function T.current(w,e)
local p=w.plan
return e.scout and ready(w,p)and p.site==e.scout and p.uid==e.scoutUid and p.attacker==e.owner
and p.lookout==e.person and w.event==e
end
function T.bind(w,e)
local p=w.plan
if e.scout and ready(w,p)and not p.scouted and p.site==e.scout and p.uid==e.scoutUid
and p.attacker==e.owner then p.lookout=e.person end
end
function T.discover(w,S,C,e)
if not T.current(w,e)or w.plan.scouted then return end
w.plan.scouted=true
S.say(w,"Rival scouts",e.name.." is watching "..C.sites[e.scout].label..". Take out the lead scout to delay the raid by six hours.")
end
function T.stopped(w,S,C,e)
if e.stopped or not T.current(w,e)then return false end
local p=w.plan
e.stopped,p.scouted,p.lookout=true,true,nil
p.at+=T.delay*3600
S.say(w,"Scouts stopped",C.groups[p.attacker].label.." delayed the raid on "..C.sites[p.site].label.." until "..S.raidTime(w)..".")
return true
end

function T.health(w,S,r,call,exists,dead,pos)
if not w.options.alerts then return end
local o=r.officer
local h,i,uid,x,y,z
if o then
h,i,uid,x,y,z=o.h,o.i,o.uid,o.wx,o.wy,o.wz
else
local b=r.scouts and r.scouts.attack==w.war and r.scouts.boss
local v=r.visit
if b and b.identity then
h,i,uid=b.h,b.branch,b.identity.uid
elseif v and v.e==w.event and v.e and v.e.kind=="Funeral" then
h,i,uid=v.lead,v.e.site,v.e.person
end
if not h or not exists(h)or dead(h)~=false then return end
x,y,z=pos(h)
end
if not z or h==r.me or(r.x-x)^2+(r.y-y)^2+(r.z-z)^2>130^2 then return end
local j=w.job
local target=j and j.active and j.uid==uid and(if i==0 then j.hunt and j.hunt.found else j.site==i)
local branch=w.bases[i]
if i~=0 and(not branch or branch.owner=="Crew" or branch.head.uid~=uid or branch.head.due)then return end
if not target and(not branch or S.rank(w,i)~="Boss")then return end
local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
if type(hp)~="number" or hp<=0 then return end
local max=call("PED::GET_PED_MAX_HEALTH","h->i32",h)
if type(max)~="number" or hp>=max or max<=0 then return end
if call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",r.me,h,true,false)~=true then return end
return{name=S.displayName(if target then j else branch.head),ratio=hp/max}
end
function T.meter(q,rect,label,face,ink,white,gold,red)
local x,y,w=565,42,310
local pct=math.clamp(math.ceil(100*q.ratio),1,99)
local c=if pct<=25 then red else gold
label(q.name,x,y,w-62,white,face(20,true))
label(pct.."%",x+w-61,y,61,c,face(20,true),1)
rect(x,y+27,w,6,ink,2,.74)
rect(x,y+27,math.max(2,w*q.ratio),6,c,2)
end
return T
end)()

local HuntPlans=(function()
local call="stand_cellphone"
local map="stand_checkmap"
local photo="stand_camera_takephoto"
local selfie="stand_cellphone_camera_selfie"
local food="stand_eat_handheldfood"
local drink="stand_drink"
local smoke="stand_smoke"
local look="stand_inspect"
local notes="stand_write_notebook"
local list="stand_clipboard_inventory"
local view="stand_binoculars"
local read="stand_read_magazine"
local stretch="stand_stretch"
local function plan(poi,foot,stops,mode,guards,activity,route,shuttle)
return{poi=poi,mode=mode or "foot",activity=activity or foot,fallback=foot,
stops=stops,guards=guards,route=route,shuttle=shuttle}
end
return{
plan(630,"Follow the coffee run toward Sipster.",
{{-12,4,8,food,drink},{-27,14,6,drink,call},{-6,17,5,call,look}}),
plan(637,"Check the pumps for someone on the phone.",
{{-20,6,6,call,smoke},{-10,-11,8,list,look},{-27,-6,5,look,call}},
"car",1,"Watch for a car circling the wash.",
{{-24,-18},{-82,-21},{-80,53},{17,52}}),
plan(2337,"Look for someone photographing the art.",
{{8,-9,7,photo,call},{15,5,4,look,notes},{3,12,6,"stand_cellphone_camera",photo}}),
plan(2482,"Check the cars near the charger.",
{{13,-34,9,list,look},{2,-25,6,photo,call},{24,-19,5,call,notes}},
"car",2,"Look for a short test drive by the showroom.",
{{6,-34},{87,-19},{87,-91},{-11,-91}}),
plan(209,"Watch for a warm-up on the way to the deli.",
{{-5,10,7,stretch,look},{-16,22,8,"stand_stretch_arms",stretch},{-23,9,6,"stand_proteinshake",drink}}),
plan(752,"Look for a tourist posing for selfies.",
{{12,-8,7,selfie,photo},{23,4,9,drink,call},{12,18,6,"stand_cellphone_camera",look}}),
plan(542,"Watch the short walk between cafe and shops.",
{{8,5,6,drink,food},{-9,8,8,"stand_browse_armscrossed",look},{-17,-6,5,call,drink}}),
plan(255,"Look for a shopper comparing prices.",
{{6,-8,6,notes,call},{21,-7,8,"stand_browse_armscrossed",look},{20,9,6,call,notes}}),
plan(59,"Look for someone inspecting the bodywork.",
{{11,-15,7,look,notes},{22,-4,6,smoke,call},{5,8,6,call,photo}},
"bike",0,"Watch for a lone rider testing a motorcycle.",
{{2,-9},{95,-11},{95,47},{-36,46},{-39,-13}}),
plan(218,"Watch for a selfie outside the tattoo shop.",
{{6,9,7,selfie,call},{11,-7,6,look,smoke},{17,-19,6,call,selfie}}),
plan(764,"Look for someone comparing electronics.",
{{7,8,5,look,notes},{18,0,7,"stand_tablet",call},{10,-16,6,call,look}}),
plan(457,"Watch the walk from deli to opera house.",
{{-6,-7,7,food,drink},{-11,11,8,read,call},{9,21,6,photo,look}}),
plan(742,"Watch for binoculars near the beach bar.",
{{-17,15,8,view,photo},{2,23,6,drink,call},{14,7,6,photo,look}},
"boat",1,"Look for a boat north of the beach bar.",
{{-61,31},{-103,64},{-40,106},{45,84},{-12,72}}),
plan(1684,"Follow a takeout order toward Hyper Ink.",
{{5,-10,6,food,drink},{9,-29,7,look,smoke},{-5,-20,6,call,look}}),
plan(211,"Watch for a beach workout.",
{{11,-9,7,"stand_squats",stretch},{13,12,7,stretch,call},{-2,17,8,"stand_burpee","stand_stretch_arms"}}),
plan(2075,"Look for a smoke break outside the restaurant.",
{{-7,6,8,smoke,call},{-24,1,5,call,look},{-20,-14,6,"stand_armscrossed",look}}),
plan(405,"Follow the pizza break down the block.",
{{-10,-6,7,food,drink},{-27,-4,5,call,look},{-21,10,6,drink,food}}),
plan(527,"Watch for someone heading to Blazed Burgers.",
{{-3,-7,5,call,notes},{-6,-23,8,food,drink},{9,-12,6,drink,call}}),
plan(686,"Watch for a bagel run past Simply Sound.",
{{-6,-4,6,food,drink},{9,4,5,drink,call},{3,17,7,look,notes}}),
plan(2466,"Look for someone photographing the theatre.",
{{12,-6,6,photo,look},{22,-15,5,call,notes},{19,4,8,"stand_cellphone_camera",photo}}),
plan(632,"Watch the walk between cocktail huts.",
{{8,-6,7,drink,call},{6,-19,8,"stand_drink_cellphone",drink},{-7,-29,5,selfie,call}}),
plan(654,"Watch for a detour to Volcano Coffee.",
{{-7,6,5,call,look},{-21,7,9,drink,call},{-14,-6,6,read,drink}}),
plan(460,"Watch for someone finishing a cold dessert.",
{{8,-7,8,food,drink},{17,-16,6,selfie,call},{20,2,5,drink,look}}),
plan(452,"Watch the takeout line for a phone call.",
{{8,-11,8,call,look},{18,-5,5,food,drink},{11,8,6,smoke,call}}),
plan(738,"Look for a dancer near the bar.",
{{4,-7,9,"stand_dance_latin_low",drink},{12,5,7,drink,call},{7,17,6,selfie,look}}),
plan(621,"Watch for a food run toward the work site.",
{{-9,-4,6,food,drink},{-25,-16,7,call,notes},{-27,-3,6,"stand_surveyconstruction",look}},
"car",1,"Watch for a car circling the takeout spot.",
{{-20,-13},{-73,-74},{2,-79},{20,-27},{-58,34}}),
plan(692,"Watch for a drink on the waterfront.",
{{-17,6,8,drink,smoke},{-6,-10,6,call,drink},{10,-17,7,"stand_drink_gangvibe",look}},
"boat",0,"Look west for a boat passing the Anchor.",
{{-47,12},{-92,81},{-117,1},{-66,-72}}),
plan(2572,"Watch the tattoo shop for a smoke break.",
{{-9,6,9,smoke,look},{-17,-10,5,call,notes},{-6,-19,7,"stand_cellphone_camera",look}}),
plan(118,"Look for a buyer checking the merchandise.",
{{7,8,7,look,notes},{20,5,9,"stand_browse_armscrossed",look},{9,-6,6,notes,call}}),
plan(680,"Look for a party spilling outside.",
{{10,-9,8,"stand_dance_rock_low",drink},{19,-3,7,drink,call},{14,12,6,"stand_drink_cellphone",smoke}}),
plan(2002,"Watch the charter office for a clipboard.",
{{-16,23,8,list,notes},{-8,30,7,map,look},{-23,19,6,call,look}},
"boat",1,"Watch the charter boat off the southeast shore.",
{{27,-33},{88,3},{100,-60},{18,-95}}),
plan(2037,"Look for someone plotting a paddle trip.",
{{-7,4,8,map,call},{-11,20,5,photo,look},{3,14,6,"stand_cellphone_camera",call}}),
plan(506,"Follow a snack run toward Nifty Threads.",
{{-6,-8,6,food,drink},{-16,-20,7,look,notes},{-21,-6,5,call,look}}),
plan(645,"Watch for a stock check by the mini-mart.",
{{9,12,8,list,notes},{19,22,6,call,look},{21,4,7,"stand_tablet",notes}}),
plan(2338,"Look for someone pacing after a reading.",
{{-9,-6,6,"stand_stressed",smoke},{5,3,6,call,look},{17,11,5,"stand_armscrossed",notes}}),
plan(824,"Watch for a buyer pricing jewelry.",
{{4,-10,7,"stand_browse_armscrossed",look},{-12,-17,6,notes,call},{-18,-4,6,call,look}}),
plan(523,"Look for a traveler studying a road map.",
{{-20,6,9,map,call},{-7,17,6,drink,smoke},{13,8,5,call,look}},
"bike",1,"Watch for a motorcycle on the diner road.",
{{-38,0},{-10,33},{0,82},{0,130}},true),
plan(590,"Look for a survey of the vineyard.",
{{-23,-22,7,view,look},{-28,0,8,notes,photo},{-10,-7,6,photo,call}},
"heli",1,"Look up for a helicopter circling the vines.",
{{-4,-24,49},{-108,23,58},{23,123,65},{114,-61,55}}),
plan(709,"Watch for a spectator cheering by the tents.",
{{-9,8,8,"stand_cheer",photo},{7,14,7,"stand_cheer_drink",drink},{14,-5,6,"stand_cellphone_camera_overhead",photo}}),
plan(219,"Watch the walk from tattoo shop to ShoreFront.",
{{-5,-6,6,call,smoke},{-17,5,7,look,notes},{-7,14,5,selfie,photo}}),
plan(792,"Look for a shopper comparing game prices.",
{{-10,-4,6,"stand_tablet",call},{-12,10,7,"stand_browse_armscrossed",look},{3,16,5,call,notes}}),
plan(790,"Watch for someone checking a scorecard.",
{{11,-7,9,"stand_golf_scorecard",notes},{7,13,6,look,call},{-12,17,8,"stand_golf_scorecard",notes}}),
plan(524,"Check the pumps for a driver planning a route.",
{{9,14,7,map,call},{19,2,6,list,look},{6,-12,8,smoke,drink}},
"car",2,"Watch for a car driving past the Xero pumps.",
{{4,26},{70,61},{85,-23},{11,-54}}),
plan(2502,"Look for a wildlife spotter on the bank.",
{{-32,-21,8,view,look},{-19,-6,7,photo,call},{-11,-19,6,map,notes}},
"airboat",0,"Watch the swamp west of Sal's for an airboat.",
{{-65,-29},{-90,18},{-112,-61},{-44,-103}}),
plan(458,"Look for a map reader by the hunting shop.",
{{-6,9,7,map,look},{9,12,6,food,drink},{18,-1,8,smoke,call}}),
plan(827,"Watch for a collector photographing antiques.",
{{7,-9,6,photo,look},{-10,-3,6,notes,call},{-17,13,7,"stand_cellphone_camera",look}}),
plan(371,"Follow a snack break toward the mini-mart.",
{{10,3,9,food,drink},{19,16,6,call,look},{4,18,8,drink,call}}),
plan(1128,"Look for someone surveying the island.",
{{12,14,8,view,photo},{-7,21,6,notes,map},{-12,6,7,"stand_surveyconstruction",look}},
"heli",0,"Look for a helicopter over the island.",
{{2,-7,55},{-62,105,63},{92,-5,65},{-44,-114,58}}),
plan(378,"Watch for a drink and a view of the water.",
{{10,-15,8,drink,call},{-4,-19,7,photo,look},{-13,-7,6,"stand_drink_cellphone",drink}},
"boat",1,"Look east for a boat passing the tiki bar.",
{{46,-14},{98,21},{99,-61},{49,-75}}),
plan(1241,"Watch for a stretch on the sand.",
{{-6,-16,8,stretch,look},{-16,-21,7,"stand_stretch_arms",stretch},{7,-16,7,"stand_stretch","stand_armscrossed"}}),
}
end)()

local HuntVehicles=(function()
local duty=Duty or require("./duty")
local loadModule=require
local history=Vehicles or loadModule("./vehicles")
local zero=string.rep("\0",16)
local fleet={
car={"0xBF0A70C52349C98F","0xAC66DA55BED1EB5F"},-- vise-validate: model-hash (Stanier G2 / Baller)
bike={"0xBBE573F0B7DA49A8","0x10D323D555AC74DB"},-- vise-validate: model-hash (Double-T / Sanchez)
boat={"0xCA0D7CD291657C2A"},-- vise-validate: model-hash (Dingus Como)
airboat={"0x10880FEC5B245C35"},-- vise-validate: model-hash (Airgator Airboat 09)
heli={"0x7261F9EAA39B720E"},-- vise-validate: model-hash (Maverick)
}
local classes={car="VEHICLE::IS_THIS_MODEL_A_CAR",bike="VEHICLE::IS_THIS_MODEL_A_BIKE",
boat="VEHICLE::IS_THIS_MODEL_A_BOAT",airboat="VEHICLE::IS_THIS_MODEL_A_BOAT",heli="VEHICLE::IS_THIS_MODEL_A_HELI"}
local speed={car=8.5,bike=9,airboat=6.5,boat=7.5,heli=12}
local function gap(a,b)
return(a.x-b.x)^2+(a.y-b.y)^2
end
local function bearing(a,b)
return math.atan2(a.x-b.x,b.y-a.y)
end
local function classTask(d)
if d.water then return "TASK::TASK_BOAT_MISSION" end
if d.air then return "TASK::TASK_HELI_MISSION" end
return "TASK::TASK_VEHICLE_DRIVE_TO_COORD"
end
local function supported(c,d)
return c.parking and c.parking.available(c,{
"PED::SET_PED_INTO_VEHICLE","PED::IS_PED_IN_ANY_VEHICLE","TASK::TASK_ENTER_VEHICLE",
"TASK::TASK_LEAVE_ANY_VEHICLE","VEHICLE::SET_VEHICLE_ENGINE_ON","VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS",
"ITEMSETS::CREATE_ITEMSET","ENTITY::_GET_ENTITIES_NEAR_POINT","ITEMSETS::GET_ITEMSET_SIZE",
"MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","WATER::GET_WATER_HEIGHT_NO_WAVES",
"CAMERA::IS_SPHERE_VISIBLE","ENTITY::IS_ENTITY_ON_SCREEN",
classes[d.mode],classTask(d),
})
end

return function(c)
local rt,call=c.rt,c.call
local D={}
local height,normal,ped=buffer.create(16),buffer.create(16),buffer.create(16)
local function ground(x,y,z)
buffer.writef32(normal,8,0)
if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+5,height,normal)==true then
return buffer.readf32(height,0),buffer.readf32(normal,8)
end
return nil
end
local function water(x,y,z)
local ok=call("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",x,y,z+.5,height)
if ok==true then return buffer.readf32(height,0)end
if ok==false then return false end
return nil
end
local function surface(d,x,y,z)
local floor,slope=ground(x,y,z)
if d.water then
local level=water(x,y,z)
if level and math.abs(level-z)<14 and(not floor or level-floor>(if d.mode=="airboat" then .35 else 1.15))then
return level
end
return
end
if not floor or not(math.abs(floor-z)<8 and slope>(if d.air then .98 else .9))then return end
local wet=water(x,y,floor)
if wet==nil or(wet and wet>floor-.15)then return end
if call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,floor)==(not d.air)then return floor end
return nil
end
local function footprint(d,p,a)
local reach=if d.air then 6 elseif d.water then 2.7 elseif d.mode=="bike" then 1 else 2.2
local width=if d.air then 4 elseif d.mode=="bike" then .38 else 1.1
local u,v=-math.sin(a),math.cos(a)
for _,l in ipairs({-reach,reach})do
for _,w in ipairs({-width,width})do
local z=surface(d,p.x+l*u+w*v,p.y+l*v-w*u,p.z)
if not z or math.abs(z-p.z)>.55 then return false end
end
end
return true
end
local function free(d,p)
local reach=gap(rt,p)
if reach<30^2 or reach>200^2 then return false end
if reach<(if d.air then 140 else 90)^2 and
call("CAMERA::IS_SPHERE_VISIBLE","v3,f32->b",p.x,p.y,p.z+1,if d.air then 9 else 4)~=false then return false end
return call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",p.x,p.y,p.z+1)==0
and call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",p.x,p.y,p.z,if d.air then 13 else 8,0,0)==zero
and call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",p.x,p.y,p.z,if d.air then 10 else 3.5,true,true,ped,true,true,true,true)==false
end
local function inside(h,p)
return gap(h,p)<(h.radius-6)^2
end
local function channel(d,a,b)
local steps=math.clamp(math.ceil(math.sqrt(gap(a,b))/10),2,24)
for i=1,steps-1 do
local t=i/steps
local x,y=a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t
if not surface(d,x,y,a.z)then return false end
end
return true
end
local function probe(g,d)
local h=g.hunt
local hint=d.hints[d.index]
if not hint then
local n=#d.path
if n<2 then return "no usable route" end
if d.water and not channel(d,d.path[n],d.path[1])then d.shuttle=true end
d.start=d.path[1]
d.heading=bearing(d.start,d.path[2])
if not footprint(d,d.start,d.heading)then return "departure footprint" end
if d.air then
d.path[1]={x=d.start.x,y=d.start.y,z=math.max(d.start.z+35,h.z+d.lift)}
end
d.phase="load"
return
end
local n,index=d.probes,d.index
d.probes+=1
local angle=n*2.39996
local radius=if n==0 then 0 else(3+math.floor((n-1)/7)*6)
local x,y=h.x+hint[1]+radius*math.cos(angle),h.y+hint[2]+radius*math.sin(angle)
local anchor={x=x,y=y}
local last=d.path[#d.path]
if d.probes>=36 then d.probes,d.index=0,d.index+1 end
if not inside(h,anchor)or(last and gap(anchor,last)<(if d.air then 30 else 18)^2)then return end
local z
if d.air and last then
z=h.z+math.clamp(hint[3]or 47,35,65)
local terrain=ground(x,y,z)
if terrain and terrain>z-22 then return end
else
z=surface(d,x,y,h.z)
end
if not z then return end
anchor.z=z
if not last then
if not free(d,anchor)then return end
local nextPoint=d.hints[index+1]
if not nextPoint then return end
local a=bearing(anchor,{x=h.x+nextPoint[1],y=h.y+nextPoint[2]})
if not footprint(d,anchor,a)then return end
if d.air then d.lift=math.clamp(hint[3]or 47,35,65)end
elseif d.water and not channel(d,last,anchor)then return end
table.insert(d.path,anchor)
if d.probes~=0 then d.probes,d.index=0,d.index+1 end
return nil
end

local function same(h,id)
if not h or h==zero or h==rt.me or duty.byHandle(rt,h)or not c.exists(h)then return false end
local m=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(m)=="string" and m:upper()==id:upper()
end
local function alive(a)
return same(a.h,a.model)and c.dead(a.h)==false and call("PED::IS_PED_A_PLAYER","h->b",a.h)==false
and call("PED::IS_PED_INCAPACITATED","h->b",a.h)==false
end
local function nearby(p)
local set=call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
if type(set)~="number" or set<0 then return end
local ok,list=pcall(function()
local n=call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",p.x,p.y,p.z,23,set,2)
if type(n)~="number" or n<0 or n>32 or n~=call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)then return end
local result={}
for i=0,n-1 do
local item=call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
if type(item)~="number" then return end
local h=call("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","i32->h",item)
if not h or not c.exists(h)then return end
result[h]=true
end
return result
end)
call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
if ok then return list end
return nil
end
local function occupant(d,i)
return call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",d.car,i)
end
local function empty(d)
if d.car==rt.car or call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",d.car)~=d.seats-1 then return false end
for i=-1,d.seats-2 do
if occupant(d,i)~=zero or call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",d.car,i)~=true then return false end
end
return true
end
local function match(d)
local p=d.start
local list=nearby(p)
if not list then return end
local found
for h in pairs(list)do
if d.before[h]or not same(h,d.model)then continue end
d.car=h
local x,y,z=c.pos(h)
local a=call("ENTITY::GET_ENTITY_HEADING","h->f32",h)
local s=call("ENTITY::GET_ENTITY_SPEED","h->f32",h)
if not z or(x-p.x)^2+(y-p.y)^2>1.7^2 or math.abs(z-p.z)>2.2 or not a or math.cos(a-d.heading)<.96
or not s or s>1.8 or c.dead(h)~=false or not empty(d)then
d.before[h]=true
elseif found then
d.ambiguous,d.car=true,nil
return
else found=h end
d.car=nil
end
d.car=found
return found
end
local function release(d)
if d.loading then
call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",d.model)
d.loading=nil
end
end
local pending
function D.sweep(dt)
local d=pending
if not d then return end
d.waited+=dt or 0
if not d.car and not d.ambiguous and d.waited<3 then match(d)end
if d.car and same(d.car,d.model)then
local buf=buffer.create(16)
buffer.writestring(buf,0,d.car,16)
if not d.relinquish and not d.deleted and empty(d)and d.waited<3 then
call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",d.car,true,true)
call("ENTITY::DELETE_ENTITY","buf->",buf)
d.deleted=true
if c.exists(d.car)then return end
elseif not d.relinquish and d.waited<1 and d.car~=rt.car then return
else call("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED","buf->",buf)end
elseif not d.car and not d.ambiguous and d.waited<3 then return end
release(d)
pending=nil
end
local function retire(d)
if d.retired then return end
d.retired=true
if not d.queued then
release(d)
return
end
d.waited=0
pending=d
D.sweep(0)
end
function D.clear(g)
if not g then return end
if g.ride then history.lost(c,g.ride,g.world)retire(g.ride)end
g.ride,g.seated,g.riding=nil,nil,nil
end
local function aboard(d)
return d.car and d.car~=rt.car and same(d.car,d.model)
and occupant(d,-1)==d.crew[1].h and alive(d.crew[1])
end
local function cleanSeats(d)
if not same(d.car,d.model)or d.car==rt.car or c.dead(d.car)~=false then return false end
for i=-1,d.seats-2 do
local h=occupant(d,i)
local a=d.crew[i+2]
if h~=zero and(not a or a.h~=h or not same(h,a.model))then return false end
end
return true
end
local function disembark(d)
if not d.car or not d.boarded or d.leaving or not cleanSeats(d)then return end
if d.water or(call("ENTITY::GET_ENTITY_SPEED","h->f32",d.car)or 100)>2 then return end
if d.air then
local x,y,z=c.pos(d.car)
if not z or math.abs(d.start.z-z)>2.5 or(x-d.start.x)^2+(y-d.start.y)^2>25 then return end
call("VEHICLE::SET_VEHICLE_ENGINE_ON","h,b,b,b->",d.car,false,true,false)
end
d.leaving=true
for i,a in ipairs(d.crew)do
if alive(a)and occupant(d,i-2)==a.h then call("TASK::TASK_LEAVE_ANY_VEHICLE","h,i32,i32->",a.h,0,0)end
end
end
local function cancel(d)
if d.boarded and not d.started then
for i,a in ipairs(d.crew)do
if alive(a)and call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",a.h,false,false,false)==false then
call("TASK::CLEAR_PED_TASKS","h,b->",a.h,true)
end
end
end
disembark(d)
end
function D.interrupt(g)
local d=g.ride
if not d then return false end
local now=g.world and g.world.t or 0
if not d.interrupted then
d.interrupted=true
history.lost(c,d,g.world)
cancel(d)
d.watchStop=now+.5
if not d.car then retire(d)end
elseif not d.water and not d.air and not d.leaving and now>=d.watchStop then
d.watchStop=now+.5
disembark(d)
end
local active=not d.retired and aboard(d)or false
g.riding,g.seated=active,active
return active
end
local function stop(g,d,why)
history.lost(c,d,g.world)
if c.log then c.log("Contract transport / "..d.mode.." / "..tostring(why))end
if not d.interrupted then cancel(d)end
if d.car and not cleanSeats(d)then d.relinquish=true end
retire(d)
g.riding,g.seated,g.rideFallback,g.ride=false,false,true,nil
return false
end
local function book(g,d)
if not d.loading then
call("STREAMING::REQUEST_MODEL","u64->",d.model)
d.loading=d.age
end
if d.age-d.loading>5 then return "model timeout" end
if call("STREAMING::HAS_MODEL_LOADED","u64->b",d.model)~=true then return end
local seats=call("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS","u64->i32",d.model)
if not seats or seats%1~=0 or seats<#d.crew or seats>12 or call(classes[d.mode],"u64->b",d.model)~=true then return "model or seats" end
d.seats=seats
local p=d.start
if not free(d,p)or not footprint(d,p,d.heading)then return "departure blocked" end
d.before=nearby(p)
if not d.before then return "traffic unavailable" end
local taken=call("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",d.model,p.x,p.y,p.z+.5,d.heading)
if taken==0 then return end
if taken~=1 then return "vehicle declined" end
d.queued,d.phase=d.age,"wait"
return nil
end
local function board(g,d)
if d.age-d.queued>3 then return "vehicle timeout" end
if not match(d)then
if d.ambiguous then return "ambiguous arrival" end
return
end
release(d)
local boardNormally=g.hunt.found or gap(rt,d.start)<70^2
local reach=0
for _,a in ipairs(d.crew)do
if not alive(a)or call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",a.h,true,false,false)~=false then return "party unavailable" end
local x,y,z=c.pos(a.h)
if not z then return "party moved" end
reach=math.max(reach,(x-d.start.x)^2+(y-d.start.y)^2)
if(x-rt.x)^2+(y-rt.y)^2<65^2 or call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",a.h)~=false then boardNormally=true end
end
if boardNormally and reach>(if d.water then 8 else 32)^2 then return "boarding in view" end
if not cleanSeats(d)or not empty(d)then
d.relinquish=true
return "seat taken"
end
call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",d.car,true,true)
d.boarded,d.phase,d.timeout=d.age,"seat",if boardNormally then 13 else 2
for i,a in ipairs(d.crew)do
call("TASK::CLEAR_PED_TASKS","h,b->",a.h,true)
if boardNormally then
call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32->",a.h,d.car,12000,i-2,1.6,0)
else
call("PED::SET_PED_INTO_VEHICLE","h,h,i32->",a.h,d.car,i-2)
end
end
return nil
end
local function drive(g,d)
local q=d.path[d.nextPoint]
local h=d.crew[1].h
local pace=speed[d.mode]
if d.air then
call("TASK::TASK_HELI_MISSION","h,h,h,h,v3,i32,f32,f32,f32,i32,f32,i32,v3,v3->",
h,d.car,zero,zero,q.x,q.y,q.z,4,pace,8,-1,24,18,0,0,0,0,0,0,0)
elseif d.water then
call("TASK::TASK_BOAT_MISSION","h,h,h,h,v3,i32,f32,u32,f32,i32->",
h,d.car,zero,zero,q.x,q.y,q.z,4,pace,0x800000,5,0)
else
call("TASK::TASK_VEHICLE_DRIVE_TO_COORD","h,h,v3,f32,i32,u64,i32,f32,f32->",
h,d.car,q.x,q.y,q.z,pace,0,d.model,0x104083,4,7)
end
d.ordered=d.age
end
local function seat(g,d)
if not cleanSeats(d)then return "vehicle changed" end
for i,a in ipairs(d.crew)do
if not alive(a)then return "passenger unavailable" end
if occupant(d,i-2)==a.h then continue end
if d.age-d.boarded<=d.timeout then return end
if not d.water or i==1 or not aboard(d)
or call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",a.h,false,false,false)~=false then
return "boarding timed out"
end
call("TASK::CLEAR_PED_TASKS","h,b->",a.h,true)
if a.p then
call("TASK::TASK_GO_TO_COORD_ANY_MEANS","h,v3,f32,h,b,u32,f32->",a.h,a.p.x,a.p.y,a.p.z,1,zero,false,0,-1)
end
end
call("VEHICLE::SET_VEHICLE_ENGINE_ON","h,b,b,b->",d.car,true,true,false)
if d.air then call("VEHICLE::SET_HELI_BLADES_FULL_SPEED","h->",d.car)end
if d.water then call("VEHICLE::SET_BOAT_ANCHOR","h,b->",d.car,false)end
d.nextPoint,d.direction,d.last,d.progress=2,1,d.start,d.age
d.started,d.phase,d.check=d.age,"travel",d.age+.25
g.seated,g.rideLeg=true,0
history.contract(g,d)
drive(g,d)
return nil
end
local function advance(d)
if d.shuttle and d.nextPoint==#d.path then d.direction=-1
elseif d.shuttle and d.nextPoint==1 then d.direction=1 end
d.nextPoint=(d.nextPoint+d.direction-1)%#d.path+1
end
local function travel(g,d)
if d.age<d.check then return end
d.check=d.age+.33
if not cleanSeats(d)or not aboard(d)then return "driver or vehicle changed" end
local x,y,z=c.pos(d.car)
if not z then return "vehicle lost" end
local p={x=x,y=y,z=z}
local goal=d.path[d.nextPoint]
local distance=gap(goal,p)
if gap(d.last,p)>3^2 or math.abs(z-d.last.z)>3 then
d.progress,d.last=d.age,p
if d.motor and not d.motor.unit.moved and gap(d.start,p)>10^2 then history.travel(g.world,d)end
end
if distance<(if d.air then 14 else 9)^2 and(not d.air or math.abs(goal.z-z)<18)then
g.rideLeg+=1
advance(d)
d.retries,d.progress,d.last=0,d.age,p
drive(g,d)
elseif gap(g.hunt,p)>(g.hunt.radius-3)^2 then
if d.age-d.ordered>3 then
local near,dist=nil,math.huge
for i,q in ipairs(d.path)do
local delta=gap(q,p)
if delta<dist and(not d.water or channel(d,p,q))then near,dist=i,delta end
end
if not near then
d.ordered=d.age
return
end
d.nextPoint=near
drive(g,d)
end
elseif d.age-d.progress>9 or d.age-d.ordered>34 then
d.retries=(d.retries or 0)+1
if d.retries>2 and not d.water and(not d.air or math.abs(z-d.start.z)<2.5)then return "blocked departure" end
if d.retries%2==0 then
d.direction=-d.direction
advance(d)
end
d.progress=d.age
drive(g,d)
end
return nil
end
local function begin(g,plan)
local list=fleet[plan.mode]
if pending or not list or not plan.route or#plan.route<2 or(g.anchor and g.anchor.interior)then return end
local choice=if plan.mode=="bike" then 1+(plan.guards or 0)else 1+((g.hunt.index or 1)%#list)
local d={mode=plan.mode,water=plan.mode=="boat" or plan.mode=="airboat",air=plan.mode=="heli",phase="probe",
model=list[choice]or list[1],path={},crew={},hints=plan.route,shuttle=plan.shuttle,index=1,probes=0,age=0}
if not supported(c,d)then return end
for _,a in ipairs(g.actors)do
if a.h==g.lead then table.insert(d.crew,1,a)
elseif not a.loss then table.insert(d.crew,a)end
end
if not d.crew[1]or d.crew[1].h~=g.lead or(d.mode=="bike" and#d.crew>2)then return end
g.ride=d
return d
end
function D.tick(g,plan,dt)
if g.rideFallback or not g.lead or not g.ready or not plan or not fleet[plan.mode]then return false end
if g.ended or g.alert then return D.interrupt(g)end
local d=g.ride or begin(g,plan)
if not d then
g.rideFallback=true
return false
end
if d.interrupted then return D.interrupt(g)end
g.riding=true
if d.phase=="probe" and gap(rt,g.hunt)>180^2 then return true end
d.age+=dt
local reason
if d.phase=="probe" then
for _=1,4 do
reason=probe(g,d)
if reason or d.phase~="probe" then break end
end
elseif d.phase=="load" then reason=book(g,d)
elseif d.phase=="wait" then reason=board(g,d)
elseif d.phase=="seat" then reason=seat(g,d)
elseif d.phase=="travel" then reason=travel(g,d)end
if reason then return stop(g,d,reason)end
return true
end
return D
end
end)()

local StreetContext=(function()
local blocks={
[1]={21,165,3},
[3]={106,583,3},
[25]={159,4041,4},
[1027]={257,550,7,267,507,4},
[2035]={421,-1959,6},
[2049]={466,213,3},
[3058]={586,-2105,4},
[4084]={707,-1790,7},
[4110]={754,2343,8},
[5138]={939,2909,7},
[7158]={1168,-1505,2},
[7171]={1268,594,96},
[7173]={1203,840,7},
[7174]={1163,998,6},
[8194]={1410,354,4},
[8199]={1416,1259,3},
[8200]={1438,1292,3},
[8202]={1418,1747,14},
[8203]={1414,1766,23},
[9214]={1548,-183,4},
[9217]={1587,240,15},
[9218]={1503,346,4},
[9219]={1576,512,4},
[9221]={1497,856,5},
[9223]={1550,1263,3,1573,1225,4},
[9224]={1470,1339,43,1585,1310,3,1500,1346,4,1447,1316,3},
[9226]={1463,1754,14},
[9227]={1500,1812,6},
[9231]={1574,2483,4},
[9232]={1468,2638,23,1577,2597,3},
[10229]={1669,-1651,4},
[10239]={1731,-145,4},
[10240]={1680,57,3,1655,33,3,1611,123,4},
[10241]={1721,188,4,1630,303,3,1641,276,4,1620,214,9},
[10242]={1600,368,5,1677,392,4,1732,434,3},
[10243]={1734,549,3},
[10244]={1755,750,3},
[10246]={1729,1015,6,1734,1049,5},
[10247]={1707,1121,4,1704,1245,5,1727,1182,5},
[10248]={1659,1341,6,1745,1317,4,1683,1344,3},
[10250]={1647,1745,5},
[10251]={1671,1861,4,1738,1833,3},
[10254]={1641,2382,5},
[11260]={1794,-490,3,1917,-500,5},
[11262]={1836,-262,168},
[11264]={1819,66,11},
[11266]={1788,477,4},
[11267]={1796,507,4},
[11268]={1763,656,4,1858,689,5},
[11269]={1877,854,5,1765,906,4},
[11270]={1798,966,4,1770,1021,5},
[11271]={1766,1145,4,1843,1201,5},
[11272]={1822,1349,4,1776,1394,4,1816,1315,4,1789,1317,4,1880,1370,4,1845,1312,7,1845,1349,11},
[11273]={1900,1598,11,1820,1591,6},
[11274]={1891,1601,5},
[11275]={1777,1777,5},
[11277]={1833,2094,6},
[12286]={2046,-263,5,1963,-317,128,1937,-268,13,1922,-175,3},
[12287]={2015,-54,3,1989,-88,3,2013,-87,3},
[12288]={2015,28,4},
[12290]={2016,404,3},
[12291]={1950,635,4,1935,488,7},
[12293]={1934,830,16,1993,879,46},
[12294]={1966,1081,7},
[12295]={1984,1170,6,1939,1156,5},
[12296]={1958,1341,5},
[12298]={2061,1608,5},
[12299]={2009,1785,8,1961,1856,6},
[12300]={1948,2025,2},
[13311]={2134,-35,3},
[13313]={2124,316,8},
[13318]={2094,1041,5},
[13319]={2083,1121,6,2085,1152,6},
[13320]={2084,1373,6},
[-3063]={-367,1510,4,-381,1537,3},
[-7176]={-1039,-1259,41,-1066,-1241,3},
[-1030]={-4,-959,184},
[-7175]={-1016,-997,37,-990,-1020,3},
[-6148]={-821,-564,4},
[-18405]={-2744,4365,24,-2800,4370,23,-2733,4391,28},
[-5115]={-750,939,3,-777,901,4,-738,888,3},
[-6146]={-800,-298,3,-812,-244,3},
[-3061]={-385,1842,3},
[-40938]={-6396,3626,8,-6362,3532,8,-6379,3579,8},
[-9214]={-1372,403,3,-1298,443,15,-1295,410,2},
[-8185]={-1185,1130,5,-1246,1186,5},
[-16406]={-2555,-3450,10},
[-14371]={-2097,-5489,13},
[-7160]={-1054,1394,5},
[-40936]={-6373,3845,18,-6360,3881,20},
[-2035]={-287,2235,4,-253,2212,3,-244,2176,3},
[-8175]={-1273,2860,15},
[-41965]={-6426,3059,7,-6548,3122,2},
[-18428]={-2821,723,4,-2787,759,4,-2839,763,4,-2762,769,4,-2876,773,4,-2786,736,4,-2799,690,4,-2751,695,4,-2849,696,4,-2780,787,5},
[-8203]={-1215,-1715,5,-1263,-1698,4,-1251,-1623,8,-1176,-1732,4,-1265,-1654,8},
[-8188]={-1195,707,7,-1251,642,4},
[-11277]={-1658,-2077,6,-1653,-2046,8,-1604,-1947,4},
[-16407]={-2546,-3624,10},
[-4098]={-622,-183,5,-585,-309,3,-501,-205,3},
[-11278]={-1760,-2209,5,-1705,-2177,6,-1672,-2190,5},
[-2023]={-202,4058,7,-206,4015,6,-181,4048,7,-181,4007,6,-234,4037,86},
[-10244]={-1453,-590,4,-1506,-597,3},
[-4086]={-629,1657,6},
[-2047]={-305,171,5,-281,171,3,-274,282,7,-317,243,8},
[-6151]={-915,-1037,8,-943,-1105,3,-937,-987,3,-899,-1087,8,-912,-1074,3,-820,-973,3,-912,-997,3},
[-5121]={-680,-100,5},
[-3058]={-333,2255,9,-332,2316,3},
[-1000]={-132,3963,6,-154,3954,6},
[-5113]={-669,1174,4,-662,1218,4,-695,1204,4,-714,1145,2},
[-44031]={-6860,229,14,-6808,197,14,-6830,256,12,-6856,293,13},
[-8186]={-1161,1109,7,-1151,1010,8},
[-8184]={-1125,1324,6},
[-41960]={-6403,3913,18},
[-9199]={-1393,2803,20,-1373,2876,11},
[-8191]={-1193,226,11,-1227,219,1,-1170,222,2,-1239,286,1},
[-5122]={-723,-180,3,-762,-228,3,-721,-205,3,-666,-282,53,-771,-282,3},
[-17447]={-2685,-6152,5,-2662,-6095,4},
[-11268]={-1726,-487,5,-1625,-494,4},
[-45055]={-6934,270,15,-6975,276,14,-6892,273,18,-6882,183,17},
[-3062]={-347,1614,3,-361,1729,3,-335,1735,3},
[-9228]={-1317,-1803,4},
[-14357]={-2235,-3261,12},
[-9211]={-1355,801,5},
[-32789]={-5055,-3273,5},
[-6152]={-940,-1249,5},
[-14356]={-2223,-3188,11},
[-43007]={-6593,289,9},
[-18390]={-2794,6756,119},
[-25596]={-3877,705,6},
[-2049]={-223,-71,3,-269,-49,3,-203,-86,8,-161,-67,4,-217,-40,4,-303,-15,3,-167,-100,5},
[-3080]={-387,-1254,6},
[-3067]={-418,866,3,-331,860,21},
[-13312]={-1980,157,3},
[-35850]={-5558,-1453,40},
[-44032]={-6861,146,13},
[-5102]={-798,2942,8},
[-21478]={-3224,4262,30,-3267,4254,31},
[-19428]={-2966,4636,25},
[-16358]={-2462,4174,24},
[-5118]={-778,475,4,-684,479,4,-762,462,13},
[-5120]={-641,142,27},
[-40940]={-6331,3292,6},
[-6136]={-942,1304,4},
[-5126]={-658,-822,5,-686,-838,3},
[-2048]={-307,45,3,-283,94,4,-302,117,8},
[-21477]={-3244,4361,28},
[-3072]={-353,44,3,-322,154,8},
[-41982]={-6409,367,8},
[-5124]={-775,-573,3},
[-26607]={-4098,2808,10},
[-1024]={-26,71,3,-17,98,3},
[-31703]={-4892,6649,104},
[-31733]={-4833,1894,12},
[-31765]={-4832,-3357,3},
[-24546]={-3772,4908,18},
[-19477]={-2959,-3255,10},
[-18387]={-2774,7325,71},
[-9227]={-1281,-1627,4,-1303,-1634,8},
[-11]={44,-1659,7},
[-44029]={-6865,544,2},
[-7159]={-1039,1590,5,-974,1562,5,-985,1599,4},
[-47104]={-7239,155,6},
[-31766]={-4871,-3430,7,-4931,-3427,1,-4827,-3393,2,-4849,-3374,4},
[-33813]={-5195,-3238,4},
[-15360]={-2320,159,4},
[-12304]={-1770,-2504,6},
[-43009]={-6701,-117,8},
[-41001]={-6322,-6534,3,-6394,-6404,3},
[-2037]={-250,1783,3,-253,1828,3,-296,1797,3},
[-30693]={-4774,4433,15},
[-6145]={-841,-61,3},
[-3073]={-361,-154,3},
[-27632]={-4194,2653,8},
[-23571]={-3553,-2989,2,-3586,-2911,3},
[-14372]={-2179,-5749,5},
[-9226]={-1423,-1456,3},
[-15382]={-2275,-3469,8,-2361,-3481,7},
[-15337]={-2320,3797,26},
[-48115]={-7389,2203,5},
[-6144]={-854,75,14,-862,88,3,-897,98,3},
[-26640]={-4111,-2474,22,-4078,-2519,20},
[-18472]={-2758,-6368,21,-2812,-6321,5},
[-37888]={-5918,0,6},
[-3070]={-387,324,3},
[-36838]={-5709,4238,25,-5745,4246,26},
[-41967]={-6405,2781,11},
[-13326]={-1988,-2161,6,-2072,-2109,4},
[-33770]={-5229,3530,65},
[-28671]={-4389,229,11,-4412,241,11},
[-27604]={-4240,7197,66,-4242,7171,66},
[-18407]={-2770,4130,24},
[-9176]={-1382,6444,39},
[-9213]={-1328,512,3},
[-998]={-1,4218,5,-18,4202,6},
[-2046]={-211,426,11,-187,380,27,-215,397,12},
[-17438]={-2651,-4659,3,-2667,-4725,3},
[-2042]={-270,1108,3},
[-8192]={-1182,11,1,-1212,17,8,-1186,58,1},
[-37847]={-5766,6620,16},
[-7164]={-1090,721,5},
[-45054]={-6934,369,12,-6960,461,8,-6934,326,12},
[-4097]={-519,-142,3,-565,-65,3},
[-8200]={-1210,-1217,4,-1162,-1192,3},
[-18429]={-2835,564,4},
[-7177]={-1092,-1381,4,-1071,-1317,4},
[-2045]={-162,618,3},
[-4092]={-498,688,4,-601,680,3},
[-2043]={-270,906,35},
[-18454]={-2823,-3421,5,-2756,-3364,6},
[-42985]={-6574,3760,7},
[-39908]={-6190,4528,16},
[-9198]={-1321,2895,11,-1332,2896,17},
[-18427]={-2879,825,4,-2759,917,5},
[-8205]={-1154,-1995,89,-1130,-2059,90},
[-30705]={-4766,2481,17},
[-20455]={-3146,4048,26},
[-13268]={-1932,7134,33},
[-3049]={-340,3750,9},
[-18404]={-2818,4487,25,-2792,4568,24},
[-7128]={-1102,6479,31},
[-13348]={-2028,-5645,4},
[-6135]={-938,1553,4},
[-33812]={-5145,-3186,4},
[-26618]={-4135,1009,5},
[-46080]={-7096,110,8,-7116,6,7},
[-21546]={-3303,-6588,11},
[-10213]={-1561,4380,26},
[-3076]={-384,-562,27},
[-33749]={-5174,6900,39},
[-21523]={-3272,-2961,9},
[-9219]={-1300,-403,4},
[-20454]={-3198,4263,31,-3087,4308,26},
[-8204]={-1221,-1812,4},
[-4085]={-481,1790,3,-596,1886,3},
[-17428]={-2589,-3051,11,-2596,-3180,11},
[-4099]={-529,-448,5},
[-12323]={-1901,-5500,3},
[-13346]={-1993,-5336,7,-2016,-5346,7},
[-9222]={-1281,-808,4},
[-44030]={-6798,372,10},
[-3059]={-345,2086,3},
[-2024]={-205,3976,6,-280,3963,6},
[-2056]={-184,-1221,17},
[-32791]={-4989,-3596,3},
[-20521]={-3083,-6527,5},
[-7161]={-1070,1265,6},
[-26644]={-4091,-3088,6},
[-21471]={-3351,5342,45},
[-12289]={-1778,-82,3},
[-11279]={-1656,-2370,6},
[-40939]={-6335,3494,7,-6343,3517,9},
[-15381]={-2349,-3265,12},
[-37856]={-5823,5279,69},
[-33814]={-5224,-3453,5},
[-17429]={-2588,-3288,0,-2594,-3286,10},
[-35849]={-5592,-1429,40},
[-13325]={-1978,-2004,5},
[-4100]={-520,-581,55},
[-8193]={-1220,-120,2},
[-2034]={-300,2299,4,-211,2244,3},
[-13305]={-2032,1147,6,-2059,1134,7},
[-1012]={-56,1934,3},
[-13311]={-1985,198,3},
[-21486]={-3327,2910,10},
[-7168]={-1061,145,3},
[-17433]={-2604,-3889,3},
[-23570]={-3573,-2825,5},
[-3074]={-475,-209,3},
[-9201]={-1307,2541,11,-1421,2523,14},
[-33771]={-5248,3513,65},
[-6153]={-831,-1424,6},
[-3078]={-427,-837,44},
[-4096]={-547,53,3},
[-27651]={-4281,-336,12},
[-16420]={-2530,-5715,3,-2472,-5650,3},
[-21495]={-3292,1457,5},
[-34809]={-5403,1154,69},
[-15393]={-2259,-5265,4},
[-12239]={-1884,7997,3},
[-19496]={-2907,-6384,4,-2942,-6400,6},
[-16422]={-2476,-5972,5},
[-25569]={-3870,4975,18},
[-26595]={-4092,4711,33},
[-4102]={-508,-811,159},
[-3071]={-340,232,3},
[-9177]={-1295,6393,39,-1426,6359,99},
[-24558]={-3736,2953,30},
[-3065]={-399,1262,4},
[-10242]={-1519,-194,20},
[-29696]={-4486,109,11},
[-12291]={-1766,-475,39},
[-17383]={-2659,4159,24},
[-41986]={-6536,-184,8},
[-5109]={-753,1783,5,-647,1914,4},
[-22511]={-3371,2816,13},
[-6134]={-938,1647,14},
[-15397]={-2388,-5858,9},
[-2025]={-278,3736,9},
[-14373]={-2178,-5768,12},
[-20522]={-3171,-6654,8},
[-40965]={-6250,-690,11},
[-11280]={-1737,-2417,10},
[-26580]={-4039,7183,66},
[-12272]={-1826,2707,21},
[-3046]={-321,4232,6},
[-29695]={-4489,224,13},
[-34794]={-5295,3565,66},
[-5103]={-781,2838,8},
[-1011]={-24,2220,2},
[-10245]={-1592,-666,3},
[-40943]={-6331,2775,11},
[-25587]={-3987,2123,7},
[-5116]={-755,670,5},
[-20437]={-3155,6972,140},
[-7167]={-1057,204,5},
[-11275]={-1696,-1755,7},
[-6139]={-882,884,4},
[-23548]={-3634,751,3},
[-23547]={-3560,835,7},
[-39941]={-6229,-761,9},
[-26639]={-4100,-2380,26},
[-8153]={-1276,6351,69},
[-9210]={-1303,986,3},
[-10241]={-1568,-76,3},
[-34810]={-5319,1114,58},
[-7174]={-1082,-897,3},
}
local Context={}
local function dist(a,b)
return(a.x-b.x)^2+(a.y-b.y)^2
end
local function level(a,b)
return math.abs(a.z-b.z)<3.5
end
function Context.open(rt,w,call)
local C={anchors={}}
local function sidewalk(x,y,z)
return call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,z)==false
end
local function anchor(x,y,z,r)
if math.abs(z-rt.z)<=8 and(x-rt.x)^2+(y-rt.y)^2<(117+r)^2 then
table.insert(C.anchors,{x=x,y=y,z=z,r=r})
end
end
local bx,by=math.floor(rt.x/160),math.floor(rt.y/160)
for i=bx-1,bx+1 do
for j=by-1,by+1 do
local block=blocks[i*1024+j]
if block then
for k=1,#block,3 do anchor(block[k],block[k+1],block[k+2],32)end
end
end
end
local people={}
local samples=rt.civilianSites or{}
for i=#samples,math.max(1,#samples-23),-1 do
local p=samples[i]
if p.t<=w.t and w.t-p.t<=90 and dist(p,rt)<140^2 and math.abs(p.z-rt.z)<6 then
local duplicate=false
for _,q in ipairs(people)do
if dist(q,p)<3^2 and level(q,p)then duplicate=true break end
end
if not duplicate and sidewalk(p.x,p.y,p.z)then table.insert(people,p)end
end
end
for _,p in ipairs(people)do
local others=0
for _,q in ipairs(people)do
if p~=q and level(q,p)and dist(q,p)<=23^2 then
others+=1
if others==2 then
local covered=false
for _,a in ipairs(C.anchors)do
if level(a,p)and dist(a,p)<8^2 then covered=true break end
end
if not covered then anchor(p.x,p.y,p.z,17)end
break
end
end
end
end
function C.supports(p)
for _,a in ipairs(C.anchors)do
if level(p,a)and dist(p,a)<=a.r^2 then return true end
end
return false
end
function C.safe(p)
return not p.interior and C.supports(p)and sidewalk(p.x,p.y,p.z)
and sidewalk(p.x-1.5,p.y,p.z)and sidewalk(p.x+1.5,p.y,p.z)
and sidewalk(p.x,p.y-1.5,p.z)and sidewalk(p.x,p.y+1.5,p.z)
end
function C.link(a,b)
if not level(a,b)or dist(a,b)>36^2 then return false end
local n=math.ceil(math.sqrt(dist(a,b))/3)
for k=1,n-1 do
local f=k/n
if not sidewalk(a.x+(b.x-a.x)*f,a.y+(b.y-a.y)*f,a.z+(b.z-a.z)*f)then return false end
end
return true
end
return C
end
return Context
end)()

local SaveBudget=(function()
local B={}
local MAX,DEFAULT=1048576,65536
local NEWS,REPORTS,JOURNAL="worldNews","encounterReports","inPerpetuityJournalV1"
local rolling={[NEWS]=true,[REPORTS]=true,[JOURNAL]=true}

local function quoted(s)
if not s:find('[%c"\\]')then return#s+2 end
local _,esc=s:gsub('[%c"\\]',"")
local _,hex=s:gsub('[%z\1-\7\11\14-\31]',"")
return#s+2+esc+4*hex
end
local function size(v)
local kind=type(v)
if kind=="string" then return quoted(v),1 end
if kind~="table" then return#tostring(v),1 end
local n,nodes=1,1
for k,x in pairs(v)do
if type(k)=="string" then n+=quoted(k)+1 end
local bytes,count=size(x)
n+=bytes+1
nodes+=count
end
return math.max(2,n),nodes
end
B.size=size

local function recent(block,space)
local last=0
for pos in block:gmatch("()~")do
if pos>space+1 then break end
last=pos-1
end
if last<2 then return end
local part=block:sub(1,last)
if part:sub(1,1)=="!" and not part:find("~%d+!")then part=part:sub(2)end
if quoted(part)<=space+2 then return part end
end

local function fit(name,rows,bytes)
local n,nodes=1,1
for i,row in ipairs(rows)do
local cost,count=size(row)
if nodes+count>1024 or n+cost+1>bytes then
local kept=table.move(rows,1,i-1,1,{})
if name==JOURNAL and type(row)=="string" and nodes<1024 then
local part=recent(row,bytes-n-3)
if part then kept[i]=part n+=quoted(part)+1 end
end
return kept,math.max(2,n)
end
n+=cost+1
nodes+=count
end
return rows,math.max(2,n)
end

function B.open(db,prefix,key,log)
local sizes={}
local state={used=2,ceiling=MAX}
local ok,queue=pcall(db.keys)
if not ok or type(queue)~="table" then queue={}end
local function remember(k,bytes)
local total=if bytes then bytes+#k+4 else 0
state.used+=total-(sizes[k]or 0)
sizes[k]=total
end
function state.read(k,value)
remember(k,if value~=nil then size(value)else nil)
end
local function scan()
while#queue>0 do
local k=table.remove(queue)
if sizes[k]==nil then
local read,v=pcall(db.get,k)
if read then state.read(k,v)end
return
end
end
state.scan=nil
end
state.scan=scan
function state.refresh()
local listed,all=pcall(db.keys)
if listed and type(all)=="table" then
queue=all
remember("PerpetuitySharing1",nil)
sizes.PerpetuitySharing1=nil
state.scan=scan
end
end
local function notice()
if state.rolling then return end
state.rolling=true
log("Saving recent history first / "..prefix:sub(1,-2).. " / "..math.ceil(state.used/1024).." KiB estimated across this runner. Check [luau] max_storage_bytes = 1048576 in vise.ini.")
end
function state.summary()
local msg="~"..math.ceil(state.used/1024).." KiB across saves"
if state.scan then return "Measuring saved data" end
if state.rolling then return msg.." / rolling history" end
return msg
end
local function write(k,v,n)
if db.set(k,v)~=true then return false end
remember(k,n)
return true
end
local function pool()
local free=state.ceiling-state.used
for h in pairs(rolling)do free+=(sizes[prefix..h]or 0)-#prefix-#h-4 end
return free
end
local function reserve()
return math.clamp(math.floor(pool()/5),2048,65536)
end
local function available(k)
return state.ceiling-state.used+(sizes[k]or 0)-#k-4-reserve()
end
local function pressure(k,bytes)
local before=state.used-(sizes[k]or 0)
local projected=before+bytes+#k+4
return projected>state.used and projected>=DEFAULT-512
end
local function share(name,growth)
local free=pool()-reserve()-(growth or 0)
return math.max(0,math.floor(free/(if name==JOURNAL then 2 else 4)))
end
local function rebalance(k,v,n)
local changed={}
local growth=if k==prefix..key then n+#k+4-(sizes[k]or 0)else 0
if growth>0 then
local room=state.ceiling-state.used
for h in pairs(rolling)do
room+=math.max(0,(sizes[prefix..h]or 0)-#prefix-#h-6)
end
if room<growth then return false end
end
local function attempt()
if state.ready then
for _,name in ipairs({NEWS,JOURNAL,REPORTS})do
if available(k)>=n then break end
local h=prefix..name
local bytes=(sizes[h]or 0)-#h-4
local limit=share(name,growth)
if h==k or bytes<=limit then continue end
local rows=db.get(h)
if type(rows)~="table" or#rows==0 or size(rows)~=bytes then continue end
local smaller,m=fit(name,rows,math.max(limit,bytes-(n-available(k))))
if m<bytes and write(h,smaller,m)then
table.insert(changed,{h,rows,bytes})
end
end
end
return write(k,v,n)
end
local ok,done=pcall(attempt)
if ok and done then notice()return true end
for _,prior in ipairs(changed)do
local restored,result=pcall(write,table.unpack(prior))
if not restored or not result then log("History restore failed / "..prior[1])end
end
if not ok then error(done)end
return false
end
local function history(name,k,rows)
local function window()
return fit(name,rows,math.max(available(k),share(name)))
end
local value,n=window()
if n>available(k)and n>2 then
return rebalance(k,value,n)
end
if write(k,value,n)then
if value~=rows then notice()end
return true
end
if not pressure(k,n)then return false end
local old=state.ceiling
state.ceiling=math.min(old,math.max(DEFAULT,state.used))
local less,m=window()
if rebalance(k,less,m)then return true end
state.ceiling=old
return false
end
function state.set(name,v)
local k=prefix..name
if rolling[name]and type(v)=="table" then return history(name,k,v)end
local n,nodes=size(v)
if write(k,v,n)then return true end
if name==key and nodes<=1024 and state.ready and pressure(k,n)then
local previous=state.ceiling
state.ceiling=math.min(previous,math.max(DEFAULT,state.used))
if rebalance(k,v,n)then return true end
state.ceiling=previous
end
return false
end
return state
end
return B
end)()

local Vault=(function()
local Vault={}
local REQUEST,REPLY="inperpetuity.db.request","inperpetuity.db.reply"
local SCHEMA="PerpetuitySchema"
local STEP=3800

local function append(out,v,depth)
local t=type(v)
if t=="string" then
assert(not v:find("\0",1,true),"NUL in text")
table.insert(out,#v..":")
table.insert(out,v)
elseif t=="number" then
assert(v==v and math.abs(v)<math.huge,"nonfinite number")
table.insert(out,"n"..tostring(v)..";")
elseif t=="boolean" then
table.insert(out,if v then "t" else "f")
else
assert(t=="table" and depth<48,"invalid object")
table.insert(out,"{")
for k,x in pairs(v)do
assert(type(k)=="string" or type(k)=="number","invalid key")
append(out,k,depth+1)
append(out,x,depth+1)
end
table.insert(out,"}")
end
end
function Vault.encode(v)
local out={"P1"}
append(out,v,0)
return table.concat(out)
end
local function parse(s,i,depth)
local c=s:sub(i,i)
if c=="{" then
assert(depth<48)
local t,k,v={}
i+=1
while s:sub(i,i)~="}" do
k,i=parse(s,i,depth+1)
assert((type(k)=="string" or type(k)=="number")and t[k]==nil,"invalid save key")
v,i=parse(s,i,depth+1)
t[k]=v
end
return t,i+1
elseif c=="t" or c=="f" then return c=="t",i+1
elseif c=="n" then
local stop=assert(s:find(";",i+1,true))
local n=assert(tonumber(s:sub(i+1,stop-1)))
assert(math.abs(n)<math.huge)
return n,stop+1
end
local sep=assert(s:find(":",i,true))
local len=assert(tonumber(s:sub(i,sep-1)))
assert(len>=0 and len%1==0 and sep+len<=#s)
return s:sub(sep+1,sep+len),sep+len+1
end
function Vault.decode(s)
assert(s:sub(1,2)=="P1","unsupported save")
local v,i=parse(s,3,0)
assert(i==#s+1,"trailing bytes")
return v
end
local function chunks(s)
local a={}
local i=1
while i<=#s do
local j=math.min(i+STEP-1,#s)
while j<#s and math.floor(s:byte(j+1)/64)==2 do
j-=1
assert(j>=i,"invalid UTF-8")
end
table.insert(a,s:sub(i,j))
i=j+1
end
return a
end
local function transport(bus)
local id,active=0,nil
bus.on(REPLY,function(msg)
if not active or type(msg)~="table" or msg.id~=id then return end
local total=msg.total or 1
local index=msg.index or 1
if msg.ok~=true or(active.count and total~=active.count)or index~=#active+1 and total~=0 then
active.failed=true
return
end
active.count=total
if total~=0 then table.insert(active,msg.data or "")end
end)
return function(op,key,data)
id+=1
local a={}
active=a
if data then
local parts=chunks(data)
for i,v in ipairs(parts)do
bus.emit(REQUEST,{op=op,id=id,key=key,index=i,total=#parts,data=v})
if a.failed then break end
end
else
bus.emit(REQUEST,{op=op,id=id,key=key})
end
active=nil
assert(not a.failed and a.count==#a,"Storage plugin did not confirm "..op)
if op=="get" and#a==0 then return nil end
return table.concat(a)
end
end

function Vault.open(vise,log)
local db={native=true}
local legacy=vise.storage
local request=transport(vise.events)
local list,position,tx
local function abort()
if tx then
tx=nil
if not pcall(request,"abort")then db.fault="Save rollback unconfirmed. Restart the runner." end
end
end
local function begin()
assert(not tx and not db.fault)
request("begin")
tx=true
end
local function finish()
local ok,why=pcall(request,"commit")
if not ok then
db.fault="Commit unconfirmed. Restart the runner before continuing."
abort()
error(why)
end
tx=nil
end
function db.atomic(fn)
assert(db.ready and not db.fault)
if tx then return fn()end
local ok,why=pcall(function()
begin()
assert(fn(),"Save transaction refused")
finish()
end)
if not ok then abort()log("SQLite / "..tostring(why))end
return ok
end
function db.get(key)
assert(db.ready and not db.fault)
local raw=request("get",key)
if raw~=nil then return Vault.decode(raw)end
return nil
end
function db.set(key,value)
assert(db.ready and not db.fault)
request("set",key,Vault.encode(value))
return true
end
function db.remove(key)
assert(db.ready and not db.fault)
request("remove",key)
return true
end
function db.keys()
assert(db.ready and not db.fault)
local raw=request("keys")
return if raw=="" then{}else string.split(raw,"\n")
end
function db.backup()
assert(db.ready and not tx and not db.fault)
request("backup")
return true
end
function db.archive(prefix)
assert(tx)
request("archive",prefix)
return true
end
function db.campaigns()
assert(db.ready and not db.fault)
local s=request("keys","campaigns")
return if s=="" then{}else string.split(s,"\n")
end
local function migrate()
if not list then
local status=request("hello","order1")
if status:sub(-7)=="+order1" then
status=status:sub(1,-8)
function db.order(op,key,body)
assert(db.ready and not db.fault and not tx)
return request("order"..op,key,body)
end
end
if status=="ready" then
assert(request("get",SCHEMA)==Vault.encode(1),"Unsupported or incomplete save database")
db.ready=true
return
end
assert(status=="new" or status=="legacy","Cannot verify storage")
list=legacy.keys()
assert(type(list)=="table" and(#list>0 or status=="new"),"Existing VISE save unreadable. Check max_storage_bytes before importing.")
position=1
begin()
return
end
if position<=#list then
local key=list[position]
assert(key~=SCHEMA)
local value=legacy.get(key)
assert(value~=nil,"Missing legacy key")
local raw=Vault.encode(value)
request("set",key,raw)
assert(request("get",key)==raw,"Import verification failed")
position+=1
return
end
request("set",SCHEMA,Vault.encode(1))
finish()
db.ready=true
log("SQLite import verified / "..#list.." keys. Original VISE storage preserved.")
list=nil
end
function db.step()
if db.fault then return false,db.fault end
if db.ready then return true end
local ok,why=pcall(migrate)
if not ok then
abort()
log("Save database unavailable / "..tostring(why))
db.fault="Saves paused. Check PerpetuityStorage.asi and vise.log. Original saves preserved."
return false,db.fault
end
if db.ready then log("Perpetuity SQLite ready")return true end
return false,"Importing Perpetuity saves / "..(position-1).." of "..#list
end
db.abort=abort
return db
end
return Vault
end)()

local Records=(function()
local R={}
local function remember(j,b)
if b.hot then return end
local q=j.hot
if#q>=8 then
local old=table.remove(q,1)
old.hot=nil
if rawget(old,"data")==old.written then
old.data=nil old.written=nil
end
end
b.hot=true
table.insert(q,b)
end
local function bucket(s)
local n=0
for i=1,#s do n=(n*131+s:byte(i))%4294967296 end
return math.max(1,n)
end
function R.paging(j)
j.hot={}
j.pages={__index=function(b,k)
if k~="data" then return end
local text=j.storage.get("people."..b.id)
if type(text)~="string" or#text~=b.bytes or not text:match("^~")then
j.locked=true
error("Unreadable People page")
end
b.data=text b.written=text
remember(j,b)
return text
end}
local size,group=24,512
local idHeads=buffer.create(65536)
local nameHeads=buffer.create(65536)
local slabs,blocks={},{}
local used,serial=0,0
local get,put=buffer.readu32,buffer.writeu32
local function entry(n)
return slabs[math.floor((n-1)/group)+1],((n-1)%group)*size
end
local function locate(id,create)
local head=(id%16384)*4
local first=get(idHeads,head)
local n=first
while n~=0 do
local a,o=entry(n)
if buffer.readf64(a,o)==id then return a,o,n end
n=get(a,o+8)
end
if not create then return end
if used%group==0 then table.insert(slabs,buffer.create(group*size))end
used+=1
local a,o=entry(used)
buffer.writef64(a,o,id)
put(a,o+8,first)
put(idHeads,head,used)
return a,o,used
end
local function lookup(_,id)
if type(id)~="number" then return end
local a,o=locate(id,false)
if a then return blocks[get(a,o+12)]end
end
local function assign(_,id,b)
local a,o,n=locate(id,b~=nil)
if not a then return end
if b and not b.slot then
serial+=1
b.slot=serial
blocks[serial]=b
end
put(a,o+12,if b then b.slot else 0)
return a,o,n
end
j.retire=function(b)
if b.slot then blocks[b.slot]=nil end
end
j.index=setmetatable({},{__index=lookup,__newindex=assign})
j.reserve=function(name,uid,b)
local a,o,num=assign(nil,uid,b)
local code=bucket(name)
local old=get(a,o+16)
if old~=0 then
if code==old then return end
local prev,pos=nameHeads,(old%16384)*4
while true do
local link=get(prev,pos)
local t,z=entry(link)
if t==a and z==o then
put(prev,pos,get(a,o+20))
break
end
prev,pos=t,z+20
end
end
local head=(code%16384)*4
put(a,o+16,code)
put(a,o+20,get(nameHeads,head))
put(nameHeads,head,num)
end
setmetatable(j.names,{__index=function(_,name)
local code=bucket(name)
local n=get(nameHeads,(code%16384)*4)
while n>0 do
local a,o=entry(n)
if get(a,o+16)==code then
local b=blocks[get(a,o+12)]
if b then
local data=b.data
local first=data:find(string.format("~%.0f|",buffer.readf64(a,o)),1,true)
if first then
local spelling=data:match("^~%d+|%a%a|%d+|%d+|[^|]+|([^|]+)|",first)
if spelling and spelling:lower()==name then return true end
end
end
end
n=get(a,o+20)
end
end})
end
function R.order(send)
send("Start")
local batch,bytes,count={},0,0
local function flush()
if bytes>0 then
send("Rows",nil,table.concat(batch))
table.clear(batch)
bytes=0
end
end
local stream={}
function stream.add(key,uid)
local line=#key..":"..key..uid..";"
if bytes+#line>3800 then flush()end
table.insert(batch,line)
bytes+=#line
count+=1
end
function stream.finish()
flush()
send("Finish")
end
local start,ids
function stream.page(first,limit)
local last=math.min(count,first+limit-1)
if not start or first<start or last>=start+#ids then
local from=math.max(1,first-16)
local list={}
repeat
local page=send("Page",tostring(from+#list))
if page=="pending" then return end
local values=string.split(page," ")
assert(tonumber(values[1])==count and(#values>1 or from+#list>count),"Incomplete People order")
for i=2,#values do table.insert(list,assert(tonumber(values[i])))end
until from+#list>last
start,ids=from,list
end
return ids,count,start
end
return stream
end
function R.clean(j,b)
local data=rawget(b,"data")
if not data or not j.hot then return end
b.written=data b.bytes=#data
setmetatable(b,j.pages)
remember(j,b)
end
local sessions=setmetatable({},{__mode="k"})
function R.bind(w,storage)
local news=storage.get("editions")or{serial=0,rows={}}
assert(type(news.serial)=="number" and type(news.rows)=="table")
sessions[w]={store=storage,news=news,dirty={}}
end
function R.retire(w,story)
local s=sessions[w]
if not s then return end
local a=s.news
if#a.rows>=40 then
a.serial+=1
s.dirty["editions."..a.serial]=a.rows
a.rows={}
end
table.insert(a.rows,1,story)
s.dirty.editions=a
end
function R.more(w,S,list,cursor)
local s=sessions[w]
if not s or cursor<#list-6 then return end
local a=s.news
if s.list~=list then
s.list=list s.older=a.serial+1
end
if s.older<=0 then return end
local key="editions."..s.older
local rows=if s.older>a.serial then a.rows else s.dirty[key]or s.store.get(key)
assert(type(rows)=="table","Missing archived edition")
for _,item in ipairs(S.city.edition(rows))do table.insert(list,item)end
s.older-=1
end
function R.save(w)
local s=sessions[w]
for key,v in pairs(s.dirty)do
if not s.store.set(key,v)then return false end
end
return true
end
function R.portrait(w,generation,uid,d)
local s=sessions[w]
if not s then return end
local key="portrait."..uid
if type(d)=="table" and d.schema==1 and d.verified==true and d.uid==uid
and d.owner==s.store.owner and d.generation==generation and type(d.revision)=="number"
and d.revision>=0 and d.revision%1==0 and type(d.beard)=="boolean"
and(d.cut=="short" or d.cut=="long" or d.cut=="crop")then
if s.uid==uid and s.face and s.face.revision==d.revision then return s.face end
local face={schema=1,owner=d.owner,uid=uid,revision=d.revision,cut=d.cut,beard=d.beard,verified=true,generation=generation}
for _,k in ipairs({"paper","skin","light","shadow","hair","shirt"})do
local c=d[k]
if type(c)~="number" or c<0 or c>0xffffff or c%1~=0 then return end
face[k]=c
end
s.face,s.uid=face,uid
s.dirty[key]=face
return face
end
if s.uid~=uid then
local face=s.dirty[key]or s.store.get(key)
if face and face.owner==s.store.owner and face.uid==uid and face.verified then
face=table.clone(face)
face.generation=generation
else face=nil end
s.uid,s.face=uid,face
end
return s.face
end
function R.injury(j,uid,frame,prior)
if not frame then return end
local r=j.pending[uid]
if not r then return end
j.hits=j.hits or{}
if not r.hitCount and prior then
local previous=string.split(prior,"|")
for i=#previous,1,-1 do
r.hitCount=(r.hitCount or 0)+1
j.hits["impact."..uid.."."..r.hitCount]=previous[i]
end
end
r.hitCount=(r.hitCount or 0)+1
j.hits["impact."..uid.."."..r.hitCount]=frame
end
function R.hit(ui,j,dy,figure,injuries)
local person=ui.inspect
local r=person.report
local count=r.hitCount or#r.frames
local offset=r.offset or 0
local nextHit=(offset+ui.frame-1+dy)%count+1
if nextHit>offset and nextHit<=offset+#r.frames then
ui.frame=nextHit-offset
return
end
offset=math.clamp(if dy>0 then nextHit-5 else nextHit-1,0,count-5)
if nextHit==count then offset=count-5 end
local tracks={}
for i=1,5 do
local key="impact."..person.uid.."."..(count-offset-i+1)
local item=(j.hits and j.hits[key])or j.storage.get(key)
if not item then return end
tracks[i]=item
end
local subject=figure.subject(person)
local page=figure.details({track=table.concat(tracks,"|")},subject)
if#page.frames~=5 then return end
local pet=person.owner=="Animal" and(figure.species(subject)or "Animal")
r.frames=injuries(page,pet).frames
r.offset=offset
ui.frame=nextHit-offset
end
function R.writePeople(j)
local db=j.storage
if j.reportsDirty then
for uid,row in pairs(j.pending)do
if not db.set("injury."..uid,row)then return false end
end
for key,frame in pairs(j.hits or{})do if not db.set(key,frame)then return false end end
if not j.plan and not db.set("encounterReports",{})then return false end
end
if j.dirty or not j.plan then
local plan={version=2,serial=if j.plan then j.plan.serial else 0,ids={}}
local keep={}
for i,b in ipairs(j.blocks)do
local id=b.id
if not id then plan.serial+=1 id=plan.serial end
if not b.id or b.written~=rawget(b,"data")then
if not db.set("people."..id,b.data)then return false end
end
plan.ids[i]=id
keep[id]=true
end
if j.plan then
for _,id in ipairs(j.plan.ids)do
if not keep[id]and not db.remove("people."..id)then return false end
end
end
if not db.set(j.key,plan)then return false end
j.nextPlan=plan
end
return true
end
function R.saved(w,j)
if j.nextPlan then
j.plan=j.nextPlan j.nextPlan=nil
for i,b in ipairs(j.blocks)do b.id=j.plan.ids[i]R.clean(j,b)end
end
if j.hits then table.clear(j.hits)end
table.clear(j.pending)
j.dirty,j.reportsDirty=false,false
table.clear(sessions[w].dirty)
end
return R
end)()

local Extended={sandbox=Sandbox,circumstances=Circumstances,duty=Duty}

local Bodyguard=(function()
return function(C,S,w,rt,call,exists,dead,pos,NPC,people,notify,log,closest,Ambient)
local sandbox=if Extended then Extended.sandbox else require("./sandbox")
local team,slots,byId={},{},{}
local created,playerModel,placing
local guards={}
rt.guards=guards
rt.guard=nil
local zero=string.rep("\0",16)
local name=S.displayName or function(p)return p.name end
local function ped(name,...)
return call("PED::"..name,...)
end
local function currentModel(h)
local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return if type(id)=="string" and id~="" then id:upper()else nil
end
local function validRelationship(rel)
return type(rel)=="number" and rel~=0 and rel~=0x252FF97D
end
local function reserved(car,seat,except)
for _,other in ipairs(guards)do
local r=other.ride
if other~=except and r and r.car==car and r.seat==seat then return true end
end
return false
end
local function closeWindow(a)
local win=a.window
if not win then return end
a.window=nil
if not exists(win.car)or currentModel(win.car)~=win.model then return end
local other=call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",win.car,win.seat)
if other==zero or other==a.h then
call("VEHICLE::ROLL_UP_WINDOW","h,i32->",win.car,win.seat+1)
end
end
local function passengerDone(a,valid)
if a.passengerTarget then
a.passengerTarget=nil
if valid then call("TASK::CLEAR_PED_SECONDARY_TASK","h->",a.h)end
end
closeWindow(a)
end
local function windowStatus(a)
local r=a and a.ride
if not r or not r.aboard or r.car~=rt.car or not r.carModel or not r.seat or r.seat>2 then return nil end
return a.window~=nil
end
local function openWindow(a,manual)
if windowStatus(a)~=false then return false end
local r=a.ride
if not exists(r.car)or currentModel(r.car)~=r.carModel
or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.car,r.seat)~=a.h
or call("VEHICLE::IS_VEHICLE_WINDOW_INTACT","h,i32->b",r.car,r.seat+1)~=true then return false end
call("VEHICLE::ROLL_DOWN_WINDOW","h,i32->",r.car,r.seat+1)
a.window={car=r.car,model=r.carModel,seat=r.seat,untilAt=w.t+2,manual=manual}
a.closedFor=nil
return true
end
local function updateWindow(a)
local r=a.ride
if not r or not r.aboard or r.car~=rt.car or a.needsAid or a.prone then
passengerDone(a,true)
return
end
if r.carModel==nil then
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",r.car)
r.carModel=type(model)=="string" and call("VEHICLE::IS_THIS_MODEL_A_CAR","u64->b",model)==true and model:upper()or false
end
local win=a.window
if win and(win.car~=r.car or win.seat~=r.seat)then closeWindow(a)win=nil end
if a.waiting or a.holdFire then return end
if not a.passengerTarget then
a.closedFor=nil
if win and not win.manual and w.t>=win.untilAt then closeWindow(a)end
return
end
if win then win.untilAt=w.t+2 return end
if a.closedFor==a.passengerTarget or w.t<(a.windowAt or 0)then return end
a.windowAt=w.t+1
openWindow(a,false)
end
local standing,low,streak,sampleAt
local function joint(h,tag,old)
local idx=ped("GET_PED_BONE_INDEX","h,i32->i32",h,tag)
if type(idx)~="number" or idx<0 then
idx=ped("GET_PED_BONE_INDEX","h,i32->i32",h,old)
if type(idx)~="number" or idx<0 then return end
tag=old
end
local _,_,z=ped("GET_PED_BONE_COORDS","h,i32,v3->v3",h,tag,0,0,0)
if type(z)=="number" then return z end
end
local function sneaking()
if sampleAt and w.t<sampleAt then return low end
sampleAt=w.t+.24
local me=rt.me
if not rt.car and ped("IS_PED_RAGDOLL","h->b",me)==false and ped("IS_PED_INCAPACITATED","h->b",me)==false
and call("ENTITY::IS_ENTITY_IN_AIR","h->b",me)==false then
local head=joint(me,0x34C53E77,31086)
if head then
local left,right=joint(me,0x3EC3BB37,14201),joint(me,0xAFCE3373-0x100000000,52301)
if left and right and math.abs(left-right)<.45 then
local height=head-math.min(left,right)
if height>1.35 and height<2.1 then standing=math.max(standing or 0,height)end
if standing and height>.48*standing and height<standing*(if low then .87 else .79)then
streak=math.min(2,(streak or 0)+1)
low=streak==2
return low
end
end
end
end
low,streak=false,0
return false
end
local function slot(number)
local g={}
local who,me,dir,model,reply,delay,rejoin,actor,borrowed
local pass,retry,stream=0,0,nil
local function same(h)
local id=h~=rt.me and exists(h)and call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(id)=="string" and id:upper()==model:upper()
end
local function reserveAvailable(h)
if not borrowed then return true end
if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false then return false end
if not actor then return true end
local group=ped("GET_PED_GROUP_INDEX","h->h",h)
if group and group~=zero and group~=ped("GET_PED_GROUP_INDEX","h->h",me)then return false end
if ped("_HAS_BUDDY_GROUP","h->b",h)~=true then return true end
local owner=actor.buddyOwner
if owner and exists(owner)and ped("_ARE_BOTH_PEDS_IN_SAME_BUDDY_GROUP","h,h->b",owner,h)==true then return true end
return owner~=me and exists(me)and ped("_ARE_BOTH_PEDS_IN_SAME_BUDDY_GROUP","h,h->b",me,h)==true
end
local function owned(h)
for _,other in ipairs(guards)do if other.h==h and other~=actor then return false end end
return h~=me and same(h)and ped("IS_PED_A_PLAYER","h->b",h)==false and reserveAvailable(h)
and not(rt.scene and(rt.scene.roster[h]or rt.scene.dogs and rt.scene.dogs[h]))
and not(rt.outside and rt.outside[h])
end
local function enlisted(h)
local group=ped("GET_PED_GROUP_INDEX","h->h",h)
return group and group~=zero and ped("IS_PED_GROUP_MEMBER","h,h,b->b",h,group,true)==true
end
local function candidates(x,y,z,r)
local list=if rt.asyncCandidates then rt.asyncCandidates(x,y,z,r)else{closest(x,y,z,r)}
local free={}
for _,h in ipairs(list)do
if owned(h)and not enlisted(h)then table.insert(free,h)end
end
return free
end
local function reserve(p)
local found,i=S.crew.find(w,p.uid)
return found==p and i==0 and not p.fallen and not(S.runs and S.runs.busy(w,p.uid))
end
local function setHP(h,hp)
local zero="0x0000000000000000"
call("ENTITY::SET_ENTITY_HEALTH","h,i32,u64,u64,b,b->",h,hp,zero,zero,false,false)
end
local function standard(h)
local preset=NPC.LOADOUTS and NPC.LOADOUTS.POLICE_OFFICER
if preset and NPC.give_loadout then pcall(NPC.give_loadout,h,preset)end
end
local function supply(a)
local item,h=a.supply,a.h
if not item or a.prone or a.needsAid or a.aidCheck then return end
local hash=item.hash
if call("WEAPON::HAS_PED_GOT_WEAPON","h,u32,i32,b->b",h,hash,0,false)==true then
a.supply=nil
call("WEAPON::SET_CURRENT_PED_WEAPON","h,u32,b,i32,b,b,i32->",h,hash,true,0,false,false,0)
local ammo=call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON","h,u32->u32",h,hash)
if not ammo or ammo==0 then ammo=call("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON","u32->u32",hash)end
if type(ammo)=="number" and ammo>0 then
call("WEAPON::SET_PED_AMMO_BY_TYPE","h,u32,i32,u32->",h,ammo,item.rounds,0xE5191663)
end
elseif w.t>=a.supplyUntil then
a.supply=nil
standard(h)
notify("Bodyguard",item.label.." unavailable. Using the standard kit for this call.")
end
end
local function baseAim()return S.crew.guardAim(who,w,true)end
local function bonuses(h)
local t=who.trait
local item=S.crew.upgrades.issued(w,S.crew,who)
if item and item.hash then
local accepted=call("VISE::_GIVE_ITEM_TO_PED","h,u32,i32,i32->i32",h,item.hash,1,2)
actor.supply=item
actor.supplyUntil=w.t+(if accepted==1 or accepted==true then 4 else 0)
supply(actor)
else standard(h)end
ped("SET_PED_COMBAT_ABILITY","h,i32->",h,2)
ped("SET_PED_ACCURACY","h,i32->",h,baseAim())
local max=ped("GET_PED_MAX_HEALTH","h->i32",h)
if not borrowed and max and max>0 and call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)==max then
local goal=math.round(max*S.crew.guardHealth(who))
ped("SET_PED_MAX_HEALTH","h,i32->",h,goal)
local hp=ped("GET_PED_MAX_HEALTH","h->i32",h)
if hp and hp>max and hp<=goal then setHP(h,hp)end
end
local modifier=S.crew.upgrades.damage(w)*(if t=="Cautious" then .5 else 1)
if modifier<1 then ped("_SET_TOTAL_PED_DAMAGE_MODIFIER","h,f32->",h,modifier)end
if t=="Hotheaded" then
for i=0,18 do ped("_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE","h,i32,f32->",h,i,2)end
elseif t=="Resourceful" then
actor.ammoPerk=true
call("WEAPON::_SET_PED_INFINITE_AMMO_ALL","h,b->",h,true)
call("WEAPON::_SET_PED_INFINITE_AMMO_CLIP","h,b->",h,true)
end
end
local function party(h,state,repair)
local group=ped("GET_PED_GROUP_INDEX","h->h",me)
if type(group)~="string" or#group~=16 then return nil,"party lookup" end
if group==zero then
if not created and not state.tried and not repair then
state.tried=true
local new=ped("CREATE_GROUP","i32->h",0)
if type(new)=="string" and#new==16 and new~=zero then created=new end
end
if not created then return nil,"party creation" end
if not state.led and not repair then
state.led=true
ped("SET_PED_AS_GROUP_LEADER","h,h,b->",me,created,true)
ped("SET_GROUP_SEPARATION_RANGE","h,f32->",created,250)
ped("_SET_ENABLE_GROUP_FOLLOW","h,b->",created,true)
end
if ped("GET_PED_GROUP_INDEX","h->h",me)~=created then return nil,"party leader" end
group=created
elseif ped("DOES_GROUP_EXIST","h->b",group)~=true then
return nil,"party lookup"
end
local member=ped("IS_PED_GROUP_MEMBER","h,h,b->b",h,group,true)
if member==true then return group end
if repair or state.askAt then
local current=ped("GET_PED_GROUP_INDEX","h->h",h)
if current==group then return group end
if repair and(not current or member~=false)then return nil,"membership lookup" end
end
local now=state.wait or w.t
if now>=(state.askAt or 0)then
state.askAt=now+1
ped("SET_PED_AS_GROUP_MEMBER","h,h->",h,group)
if ped("IS_PED_GROUP_MEMBER","h,h,b->b",h,group,true)==true
or ped("GET_PED_GROUP_INDEX","h->h",h)==group then return group,nil,true end
end
return nil,"membership"
end
local function join(h,state)
local rel=ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",me)
if type(rel)~="number" or rel==0 or rel==0x252FF97D then return false,"player affinity" end
if borrowed then
if not borrowed.rel then
local now=ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)
if not validRelationship(now)then return false,"reserve affinity" end
borrowed.rel=now
end
if state.rel~=rel then
state.rel=rel
ped("SET_PED_RELATIONSHIP_GROUP_HASH","h,u32->",h,rel)
end
if ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)~=rel then return false,"guard affinity" end
ped("_BUDDY_ADD_PED","h,h->",me,h)
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,true)
return true
end
local group,why,added=party(h,state,false)
if added or state.rel~=rel or group~=state.party or(state.wait>=(state.affinityAt or 0)
and ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)~=rel)then
ped("SET_PED_RELATIONSHIP_GROUP_DEFAULT_HASH","h,u32->",h,rel)
ped("SET_PED_RELATIONSHIP_GROUP_HASH","h,u32->",h,rel)
state.rel,state.affinityAt=rel,state.wait+1
end
state.party=group
if ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)~=rel then return false,"guard affinity" end
if group then
ped("SET_PED_CAN_TELEPORT_TO_GROUP_LEADER","h,h,b->",h,group,true)
elseif state.wait<state.deadline then return false,why
else
log("Bodyguard / Using direct follow / "..why)
end
for _,k in ipairs({31,33,41,222})do ped("SET_PED_CONFIG_FLAG","h,i32,b->",h,k,k==31 or k==222)end
for _,k in ipairs({7,8,36,38,42,65})do ped("SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",h,k,k~=8 and k~=65)end
for _,k in ipairs({19,115,116})do ped("SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",h,k,false)end
ped("SET_PED_KEEP_TASK","h,b->",h,true)
ped("SET_PED_FLEE_ATTRIBUTES","h,i32,b->",h,0,false)
ped("_SET_ROBBERY_IGNORES_PED","h,b->",h,true)
ped("_BUDDY_ADD_PED","h,h->",me,h)
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,true)
return true
end
function g.claiming()return(dir and dir:pending_count()>0)or reply~=nil end
function g.actor()return actor end
function g.busy()return who or dir end
local function forgetReturn()
if who and(who.guardReturn or who.guardStance)then
who.guardReturn,who.guardStance=nil,nil
rt.dirtyAt=w.t
end
end
local function nearby(a,radius)
if not a or not who or a.identity~=who or rt.me~=me or not reserve(who)
or not owned(a.h)or dead(a.h)~=false then return false end
local x,y,z=pos(a.h)
local u,v,q=pos(me)
return z and q and(x-u)^2+(y-v)^2+(z-q)^2<=radius^2
end
function g.onContract()
local a=actor
if not a or a.lastJob==w.jobs or a.waiting then return end
a.lastJob=w.jobs
if not nearby(a,90)or(who.trust or 1)>=5 or a.aidCheck or(S.hostile and S.hostile(who.uid))
or people.downed(a.h,a)or ped("IS_PED_INCAPACITATED","h->b",a.h)~=false
or call("TASK::IS_PED_IN_WRITHE","h->b",a.h)==true then return end
who.trust=(who.trust or 1)+1
if who.trust==5 then who.trustProgress=nil end
if who.trust>=3 and not who.nickname and S.trusted then S.trusted(who,true)end
people.memory.escort(who)
S.news(w,"Crew",name(who).." backed you up. Trust "..who.trust.."/5. Perks update on the next call.")
rt.dirtyAt=w.t
end
function g.condition()
local a=actor
if not a then return end
if a.aidCheck then return "treating" end
if a.needsAid then return if a.usedAid then "spent" else "down" end
end
local function aid(p)
local a=actor
if who~=p or g.condition()~="down" then return false,"Their condition changed." end
if rt.car or not nearby(a,3.5)
or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",me,a.h,true,false)~=true then
return false,"Stand within 3.5 m with a clear view."
end
local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",a.h)
if type(hp)~="number" or hp<=0 or not people.downed(a.h,a)
or ped("IS_PED_INCAPACITATED","h->b",a.h)~=true then return false,"Wait for a confirmed injury." end
a.usedAid=true
a.aidCheck=w.t+4
ped("REVIVE_INJURED_PED","h->",a.h)
return true,"First aid attempted. Checking for recovery."
end
local function freeReserve(h)
return owned(h)and dead(h)==false and ped("GET_PED_GROUP_INDEX","h->h",h)==zero
and ped("_HAS_BUDDY_GROUP","h->b",h)==false
and ped("_GET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h->b",h)==false
and ped("IS_PED_IN_COMBAT","h,h->b",h,zero)==false
and ped("IS_PED_INCAPACITATED","h->b",h)==false and ped("IS_PED_RAGDOLL","h->b",h)==false
and ped("IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,true,false,false)==false
and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==false
and call("ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY","h->h",h)~=rt.me
end
local function blockEvents(a,block)
if borrowed then
if not block and not a.guardBlocked then return end
local now=ped("_GET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h->b",a.h)
if now==nil or now==block then return end
a.guardBlocked=block
end
ped("SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",a.h,block)
end
local function restoreReserve(h,rel)
if borrowed.rel and ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)==rel then
ped("SET_PED_RELATIONSHIP_GROUP_HASH","h,u32->",h,borrowed.rel)
end
end
function g.clear()
local a=actor
local killed
if stream then call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",model)end
pass,retry,stream=0,0,nil
local valid=a and owned(a.h)
if a then passengerDone(a,valid and dead(a.h)==false)end
if valid then
local h=a.h
killed=dead(h)
sandbox.guard(a,nil,call,baseAim)
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,false)
local owner=a.buddyOwner or me
if exists(owner)and(owner==me or currentModel(owner)==playerModel)then
ped("_BUDDY_REMOVE_PED","h,h->",owner,h)
end
if a.party then ped("REMOVE_PED_FROM_GROUP","h->",h)end
if killed then forgetReturn()dir:untrack(h)
elseif borrowed then
blockEvents(a,false)
restoreReserve(h,a.rel)
if a.sneak then call("TASK::TASK_SET_CROUCH_MOVEMENT","h,b,i32,b->",h,false,0,false)end
if people.detach then people.detach(borrowed.original)end
end
elseif a then
dir:untrack(a.h)
if borrowed and people.detach then people.detach(borrowed.original)end
elseif dir and reply and reply[1]then
local h=reply[1]
if not owned(h)or dead(h)~=false or(not reply.askAt and enlisted(h))then dir:untrack(h)
elseif borrowed and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==false then restoreReserve(h,reply.rel)
elseif reply.party then ped("REMOVE_PED_FROM_GROUP","h->",h)end
end
if dir then dir:cleanup("delete")end
actor,who,me,dir,reply,rejoin,borrowed=nil,nil,nil,nil,nil,nil,nil
if killed then
people.guard(a,true)
notify("Bodyguard",name(a.identity).." died.")
end
return killed
end
function g.request(p,treat)
if treat then return aid(p)end
if who then
if who~=p then return false,"Their assignment changed." end
local h=actor and actor.h
if h then
if not owned(h)or dead(h)==nil then return false,"Wait for them to arrive." end
if not dead(h)and(g.condition()or actor.prone or ped("IS_PED_INCAPACITATED","h->b",h)~=false
or ped("IS_PED_IN_COMBAT","h,h->b",h,zero)~=false or people.downed(h,actor))then
return false,"Wait until they are safe and back on their feet."
end
end
forgetReturn()
if dir and not actor then who=nil
elseif g.clear()then return false,name(p).." died." end
return true,name(p).." stood down."
end
if dir then return false,"The last call is still clearing." end
if S.runs and S.runs.busy(w,p.uid)then return false,"Wait for this courier to return." end
if not reserve(p)then return false,"Choose someone in reserve." end
if S.hostile and S.hostile(p.uid)then return false,"They still hold a grudge." end
local original=people.recallReserve and people.recallReserve(p.uid)
if S.stillHere and S.stillHere(p.uid,original)then return false,"They are already here." end
if original then
model=original.model
local h=original.h
if not model or original.identity~=p or original.crewSite~=0 or original.owner~=C.player or not freeReserve(h)then
return false,"Wait for them to be free."
end
borrowed,reply={original=original},{h}
else model=S.crew.model(p,Ambient)end
who,me=p,rt.me
return true,"Calling "..name(p).."."
end
local function fail(reason,message)
forgetReturn()
log("Bodyguard / "..tostring(reason))
g.clear()
notify("Bodyguard",message or "Could not join you. Try again in an open area.")
end
local height,normal,out=buffer.create(4),buffer.create(16),buffer.create(16)
local function floorAt(x,y,z)
buffer.writef32(normal,8,0)
buffer.writef32(height,0,-50000)
if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+2,height,normal)==true then
local nz=buffer.readf32(normal,8)
if nz>=.85 and nz<1.01 then return buffer.readf32(height,0)end
end
end
local function clear(x,y,z,inside,allowRoad)
local floor=floorAt(x,y,z)
if not floor or not(floor>=z-2.2 and floor<=z+.55)then return nil,"ground" end
local road=call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,floor)
if road~=false and not(road==true and allowRoad and not rt.car)then return nil,"road" end
if call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,floor+.85)~=inside then return nil,"interior" end
buffer.writef32(height,0,50000)
local wet=call("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",x,y,floor+.5,height)
if wet~=false and not(wet==true and buffer.readf32(height,0)<floor-.1)then return nil,"water" end
local car=call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",x,y,floor,if road then 16 else 4,0,0)
if car~=zero then return nil,"vehicle" end
if call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",x,y,floor,2.65,true,true,out,true,true,true,true)~=false then
return nil,"occupied"
end
for k=0,3 do
local a=k*math.pi/2
local side=floorAt(x+.68*math.cos(a),y+.68*math.sin(a),floor)
if not side or not(math.abs(side-floor)<=.35)then return nil,"edge" end
end
return floor
end
local function spot(round)
placing=true
local x,y,z=pos(me)
if not z or call("ENTITY::IS_ENTITY_IN_WATER","h->b",me)~=false
or call("ENTITY::IS_ENTITY_IN_AIR","h->b",me)~=false then return nil,nil,nil,"player" end
local inside=call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,z)
if type(inside)~="number" then return nil,nil,nil,"interior" end
local u,v=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",me)
local back=if type(u)=="number" and type(v)=="number" then math.atan2(-v,-u)else 0
local why
for i=0,4 do
local n=round*5+i
local angle=back+n*2.399963+(if number==2 then math.pi/2 else 0)
local r=4.6+(n%4)*1.47
local a,b=x+r*math.cos(angle),y+r*math.sin(angle)
local floor,reason=clear(a,b,z,inside,round>=2)
if floor then return a,b,floor end
why=reason
end
if round%3==0 then call("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",x,y,z)end
return nil,nil,nil,why
end
local function inVehicle(h,entering)
return ped("IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,entering,false,false)
end
local function ready(h)
return dead(me)==false and ped("IS_PED_A_PLAYER","h->b",h)==false
and ped("IS_PED_INCAPACITATED","h->b",me)==false and ped("IS_PED_INCAPACITATED","h->b",h)==false
and call("TASK::IS_PED_IN_WRITHE","h->b",h)==false and ped("IS_PED_RAGDOLL","h->b",h)==false
end
local function follow(a)
a.guardFight,a.against,a.nextTask,a.protecting,a.supportAt,a.flightAt=nil,nil,nil,nil,nil,nil
ped("_SET_ENABLE_BUDDY_MODE","h,b->",a.h,true)
end
local function resist(a)
local h=a.h
if w.t<(a.resistAt or 0)or a.guardFight or a.moving
or ped("_IS_PED_INTIMIDATED","h->b",h)~=true or not ready(h)
or inVehicle(h,true)~=false or ped("IS_PED_IN_COMBAT","h,h->b",h,zero)~=false then return end
a.resistAt=w.t+2
if not borrowed then ped("_SET_ROBBERY_IGNORES_PED","h,b->",h,true)end
call("TASK::_EASE_PED_OUT_OF_INTIMIDATED_TASK","h,b->",h,true)
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,true)
end
local function freeOnFoot(a)
local h=a.h
if not ready(h)
or inVehicle(h,true)~=false or inVehicle(me,true)~=false
or ped("IS_PED_GETTING_INTO_A_VEHICLE","h->b",h)==true
or ped("IS_PED_GETTING_INTO_A_VEHICLE","h->b",me)==true
or call("TASK::IS_PED_GETTING_UP","h->b",h)~=false
or ped("_IS_PED_INTIMIDATED","h->b",h)~=false
or ped("IS_PED_FLEEING","h->b",h)~=false
or ped("IS_PED_IN_COMBAT","h,h->b",h,zero)~=false
or ped("IS_PED_SHOOTING","h->b",h)~=false
or ped("IS_PED_IN_MELEE_COMBAT","h->b",h)~=false then return false end
local function opponent(target)
return target~=me and target~=h and exists(target)and dead(target)~=true
end
return not opponent(ped("GET_CURRENT_TARGET_FOR_PED","h->h",h))
and not opponent(ped("GET_MELEE_TARGET_FOR_PED","h->h",h))
end
local function offended(a)
if S.hostile and S.hostile(who.uid)then return true end
local source=call("ENTITY::GET_LAST_ENTITY_TO_DAMAGE_ENTITY","h->h",a.h)
local function hurt(by)
return by and(source==by or call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY","h,h,b,b->b",a.h,by,true,true)==true)
end
if hurt(me)or hurt(rt.car)or(a.previousMe and source==a.previousMe)then a.playerHarm=true end
return a.playerHarm
end
function g.rebind(new)
if actor then
actor.previousMe,actor.rebound,actor.checkAt=me,true,nil
actor.party=nil
end
me=new
end
local function repair(a)
if w.t<(a.checkAt or 0)then return end
local h=a.h
local rel=ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",me)
local own=ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)
if not validRelationship(rel)or not validRelationship(own)
or(not a.rebound and a.rel==rel and own==rel)then a.checkAt=w.t+.9 return end
if not ready(h)then return end
a.checkAt=w.t+.9
if offended(a)or not playerModel or currentModel(me)~=playerModel then return end
if not same(h)or not reserve(who)then return end
if a.rebound and a.buddyOwner and a.buddyOwner~=me
and exists(a.buddyOwner)and currentModel(a.buddyOwner)==playerModel then
ped("_BUDDY_REMOVE_PED","h,h->",a.buddyOwner,h)
a.buddyOwner=nil
end
if a.rebound and not a.waiting and not borrowed then
local group=party(h,a,true)
a.party=group
if group then ped("SET_PED_CAN_TELEPORT_TO_GROUP_LEADER","h,h,b->",h,group,true)end
end
if own~=rel or a.rebound then
if not borrowed then ped("SET_PED_RELATIONSHIP_GROUP_DEFAULT_HASH","h,u32->",h,rel)end
ped("SET_PED_RELATIONSHIP_GROUP_HASH","h,u32->",h,rel)
end
if ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)~=rel then return end
if offended(a)then return end
local fighting=ped("IS_PED_IN_COMBAT","h,h->b",h,me)==true or ped("GET_CURRENT_TARGET_FOR_PED","h->h",h)==me
if fighting and inVehicle(h,true)==false and not offended(a)then
call("TASK::CLEAR_PED_TASKS","h,b->",h,true)
a.guardFight,a.against,a.nextTask=nil,nil,nil
end
if a.rebound then
ped("_BUDDY_ADD_PED","h,h->",me,h)
a.buddyOwner=me
if a.waiting then ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,false)end
end
if not a.waiting and not a.sneak and not a.ride and not a.guardFight then
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,true)
end
a.rel,a.rebound=rel,nil
end
local function stand(a)
if not a.sneak then return end
a.sneak,a.creepAt,a.crouchAt=nil,nil,nil
call("TASK::TASK_SET_CROUCH_MOVEMENT","h,b,i32,b->",a.h,false,0,false)
if not a.waiting and not a.guardFight and not a.against and not a.ride then
ped("_SET_ENABLE_BUDDY_MODE","h,b->",a.h,true)
end
end
local function creep(a,d)
if a.waiting or a.ride or a.guardFight or a.against or d>=55^2 or not sneaking()or not freeOnFoot(a)then
stand(a)
return false
end
if not a.sneak then
a.sneak=true
a.stride=nil
ped("_SET_ENABLE_BUDDY_MODE","h,b->",a.h,false)
end
if d>3.4^2 and w.t>=(a.creepAt or 0)then
call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY","h,h,v3,f32,i32,f32,b,b,b,b,b->",
a.h,me,if number==1 then -1.1 else 1.1,-1.8,0,if d>12^2 then 1.8 else 1.0,4200,1.2,true,false,false,false,false)
a.creepAt,a.crouchAt=w.t+4,w.t+.3
end
if w.t>=(a.crouchAt or 0)then
call("TASK::TASK_SET_CROUCH_MOVEMENT","h,b,i32,b->",a.h,true,0,false)
a.crouchAt=w.t+1.5
end
return true
end
local function stopOrders(a)
passengerDone(a,true)
a.intercept,a.strictFight=nil,nil
local busy=a.guardFight or a.against or ped("IS_PED_IN_COMBAT","h,h->b",a.h,zero)==true
if busy and inVehicle(a.h,true)==false and ready(a.h)and not offended(a)then
call("TASK::CLEAR_PED_TASKS","h,b->",a.h,true)
end
a.guardFight,a.against,a.nextTask,a.protecting,a.supportAt,a.flightAt=nil,nil,nil,nil,nil,nil
a.stride,a.far,a.search,a.moving=nil,nil,nil,nil
end
local function orders(a)
local idleDefense=a.defensive and not a.guardFight and not a.passengerTarget
if not(a.waiting or a.holdFire or idleDefense)or w.t<(a.orderAt or 0)then return end
a.orderAt=w.t+.7
if not ready(a.h)then return end
if a.ride and a.ride.aboard and ped("IS_PED_DOING_DRIVEBY","h->b",a.h)==true and not offended(a)then
call("TASK::CLEAR_PED_SECONDARY_TASK","h->",a.h)
end
if a.waiting then
if inVehicle(a.h,false)==true then return end
if a.ride then a.ride=nil end
if inVehicle(a.h,true)==false and w.t>=(a.postedUntil or 0)and not offended(a)then
call("TASK::TASK_STAND_STILL","h,i32->",a.h,8000)
a.postedUntil=w.t+7
end
elseif(a.holdFire or idleDefense)and not a.ride and ped("IS_PED_IN_COMBAT","h,h->b",a.h,zero)==true
and not offended(a)and inVehicle(a.h,true)==false then
local carry=a.intercept
stopOrders(a)
if idleDefense and not a.holdFire then a.intercept=carry end
follow(a)
end
end
function g.command(cmd)
local a=actor
if not a or not who or not reserve(who)or not owned(a.h)or dead(a.h)~=false then
return false,"Wait for them to arrive."
end
if cmd~="wait" and cmd~="follow" and cmd~="hold" and cmd~="defensive" and cmd~="window" then return false,"Unknown order." end
if a.prone or a.aidCheck or a.needsAid or not ready(a.h)then return false,"Wait until they are back on their feet." end
if offended(a)then return false,"They won't take orders right now." end
local h=a.h
local status
if cmd=="window" then
if a.window then
a.closedFor=a.passengerTarget
closeWindow(a)
return true,"Passenger window up."
end
if not openWindow(a,true)then return false,"Passenger window unavailable." end
return true,"Passenger window down."
elseif cmd=="hold" then
a.holdFire=not a.holdFire
if a.holdFire then stopOrders(a)end
status=if a.holdFire then " is holding fire." else " can fire again."
elseif cmd=="defensive" then
a.defensive=not a.defensive
if a.defensive then stopOrders(a)end
status=if a.defensive then " will respond only to threats." else " is back on regular duty."
else
a.waiting=cmd=="wait"
if a.party then ped("SET_PED_CAN_TELEPORT_TO_GROUP_LEADER","h,h,b->",h,a.party,not a.waiting)end
a.orderAt,a.postedUntil=nil,nil
if a.waiting then
stand(a)
stopOrders(a)
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,false)
if a.ride and not a.ride.aboard and inVehicle(h,false)==false then
call("TASK::CLEAR_PED_TASKS","h,b->",h,true)
a.ride=nil
end
else
if inVehicle(h,true)==false and not a.guardFight then call("TASK::CLEAR_PED_TASKS","h,b->",h,true)end
follow(a)
end
status=if a.waiting then " is waiting here." else " is following you."
end
if cmd=="hold" or cmd=="defensive" then
if who.guardReturn then
who.guardStance=(if a.holdFire then 1 else 0)+(if a.defensive then 2 else 0)
rt.dirtyAt=w.t
end
if not a.waiting and not a.sneak and not a.ride and not a.guardFight then
ped("_SET_ENABLE_BUDDY_MODE","h,b->",h,true)
end
a.orderAt=nil
end
blockEvents(a,a.holdFire or a.waiting or a.defensive)
orders(a)
return true,name(who)..status
end
local function jog(a,x,y,d)
if d<5^2 or a.guardFight or a.against then a.stride=nil return end
local s=a.stride
if not s then
a.stride={x=x,y=y,gap=math.sqrt(d),check=w.t+.75}
return
end
if w.t<s.check then return end
local gap=math.sqrt(d)
local moving=(x-s.x)^2+(y-s.y)^2>=.6^2
local keepingUp=moving and gap<=s.gap+(if gap>=10 then .15 else 1)
s.x,s.y,s.gap,s.check=x,y,gap,w.t+.75
if keepingUp or(s.sent and w.t-s.sent<(if moving then 8 else 3))or not freeOnFoot(a)then return end
if not borrowed and w.t>=(a.repairAt or 0)and not offended(a)then
local group,_,added=party(a.h,a,true)
if group and(added or group~=a.party)then
local rel=ped("GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",me)
if type(rel)=="number" and rel~=0 and rel~=0x252FF97D then
ped("SET_PED_RELATIONSHIP_GROUP_DEFAULT_HASH","h,u32->",a.h,rel)
ped("SET_PED_RELATIONSHIP_GROUP_HASH","h,u32->",a.h,rel)
end
ped("SET_PED_CAN_TELEPORT_TO_GROUP_LEADER","h,h,b->",a.h,group,true)
ped("_BUDDY_ADD_PED","h,h->",me,a.h)
a.buddyOwner=me
ped("_SET_ENABLE_BUDDY_MODE","h,b->",a.h,true)
end
a.party=group
a.repairAt=if not group then w.t+12 else nil
end
call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,me,10000,2.4,2.0)
s.sent=w.t
end
local function capacity(car)
local n=call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",car)
if type(n)~="number" or n%1~=0 or n<1 then return end
local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",car)
if type(id)=="string" then
local total=call("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS","u64->i32",id)
if type(total)=="number" then
if total<2 or total%1~=0 then return end
n=math.min(n,total-1)
end
if call("VEHICLE::IS_THIS_MODEL_A_BICYCLE","u64->b",id)==true then return end
if call("VEHICLE::IS_THIS_MODEL_A_BIKE","u64->b",id)==true then n=1 end
end
return math.min(n,7)
end
local function seatOf(h,car)
for seat=0,(capacity(car)or 0)-1 do
if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,seat)==h then return seat end
end
end
local function passenger(car)
for seat=0,(capacity(car)or 0)-1 do
if not reserved(car,seat,actor)and call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",car,seat)==true
and call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,seat)==zero then return seat end
end
end
local function sitting(h,car)
if ped("IS_PED_SITTING_IN_VEHICLE","h,h->b",h,car)==true then return true end
if inVehicle(h,false)~=true then return false end
local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",car)
return type(id)=="string" and call("VEHICLE::IS_THIS_MODEL_A_BIKE","u64->b",id)==true
and ped("IS_PED_GETTING_INTO_A_VEHICLE","h->b",h)==false
and ped("GET_VEHICLE_PED_IS_USING","h,b->h",h,false)==car
end
local function leave(a,r)
local h=a.h
passengerDone(a,true)
if exists(r.car)and sitting(h,r.car)then
if w.t>=(r.exitAt or 0)and ready(h)then
local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",r.car)
if type(speed)=="number" and speed>=0 and speed<2 then
call("TASK::TASK_LEAVE_ANY_VEHICLE","h,i32,i32->",h,0,0)
r.exitAt=w.t+4
end
end
return
end
if inVehicle(h,false)~=false then return end
if r.sent and not r.aboard and ready(h)then call("TASK::CLEAR_PED_TASKS","h,b->",h,true)end
a.ride,a.moving,a.rideScan=nil,nil,nil
follow(a)
end
local function ride(a,d)
local h,car,r=a.h,rt.car,a.ride
if r and r.car~=car then
if car and sitting(h,car)then
passengerDone(a,true)
a.ride={car=car,aboard=true,seat=seatOf(h,car)}
else leave(a,r)end
return
end
if not car then return end
if a.trip~=car then a.trip,a.rideScan,a.behind=car,nil,nil end
a.behind=if d>=24^2 then a.behind or w.t+2 else nil
if dead(car)~=false or not sitting(me,car)then
if r and inVehicle(me,true)==false then leave(a,r)end
return
end
if sitting(h,car)then
if not r or not r.aboard then
a.ride={car=car,aboard=true,seat=seatOf(h,car)}
if a.guardFight or a.moving then follow(a)end
a.moving=nil
elseif w.t>=(r.seatAt or 0)then
r.seatAt=w.t+1
if not r.seat or not r.carModel or r.carModel~=currentModel(car)
or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,r.seat)~=h then
r.seat=seatOf(h,car)
end
end
return
end
if r and r.sent then
local occupant=call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,r.seat)
if occupant==h then return end
if occupant~=zero then leave(a,r)return end
if d<24^2 and w.t<r.untilAt then return end
end
if w.t<(a.rideScan or 0)then return end
if inVehicle(h,true)~=false or ped("IS_PED_GETTING_INTO_A_VEHICLE","h->b",h)==true then return end
if r and r.aboard then a.ride=nil r=nil end
if r and w.t<r.catchAt then return end
a.rideScan=w.t+.7
if not ready(h)then return end
local seat=passenger(car)
if not seat then
if r and w.t>=r.untilAt then leave(a,r)end
return
end
if not r then
if a.guardFight then follow(a)end
r={car=car,catchAt=a.behind or w.t+2,untilAt=w.t+7}
a.ride=r
if d<24^2 then
r.sent,r.seat=true,seat
call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32->",h,car,7000,seat,2.0,0)
return
end
if w.t<r.catchAt then return end
end
r.seat=seat
ped("SET_PED_INTO_VEHICLE","h,h,i32->",h,car,seat)
r.catchAt=w.t+1
a.moving=true
end
local function recall(a)
local h,car=a.h,rt.car
local x,y,z=pos(h)
if a.prone or a.needsAid or a.aidCheck then a.awayHP=nil a.far=nil a.moving=nil a.stride=nil return end
if not z then return end
local d=(x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2
a.awayHP=if d>=35^2 then call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)else nil
if a.waiting then
a.stride,a.moving,a.far=nil,nil,nil
return
end
if car or a.ride then
stand(a)
if a.moving and d<15^2 and inVehicle(h,false)==true then follow(a)a.moving=nil end
a.far,a.search,a.stride=nil,nil,nil
ride(a,d)
return
end
a.rideScan,a.trip,a.behind=nil,nil,nil
resist(a)
if creep(a,d)then return end
if not(d>=55^2)then
if a.moving and d<15^2 and not a.guardFight and not a.against then follow(a)end
a.far=nil a.moving=nil a.search=nil
jog(a,x,y,d)
return
end
a.stride=nil
a.far=a.far or w.t+2
if w.t<a.far or placing then return end
a.far=w.t+1 a.moving=nil
if not ready(h)or inVehicle(h,true)~=false or inVehicle(me,true)~=false or offended(a)then return end
x,y,z=spot(a.search or 0)
a.search=(a.search or 0)+1
if z then
call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",h,x,y,z+.85,false,false,false,0)
a.moving=true
end
end
function g.assists()
if actor and me==rt.me and reserve(who)and owned(actor.h)and dead(actor.h)==false then
sandbox.guard(actor,w.options,call,baseAim)
end
end
function g.tick(dt)
if not who and not dir then return end
if actor then
delay-=dt
if delay>0 then return end
delay=.25
local h=actor.h
if me~=rt.me or not reserve(who)then g.clear()return end
local a=actor
local present=call("ENTITY::DOES_ENTITY_EXIST","h->b",h)
if present==nil then return end
if present==false and type(a.awayHP)=="number" and a.awayHP>0 then
a.missing=a.missing or w.t+2
if w.t>=a.missing then
passengerDone(a,false)
if a.waiting then
fail("Waiting actor streamed out","They left their post. Call them again when ready.")
return
end
dir:untrack(h)
borrowed=nil
rejoin={hp=a.awayHP,holdFire=a.holdFire,defensive=a.defensive,usedAid=a.usedAid,warned=a.warned,lastJob=a.lastJob}
actor=nil
end
return
end
a.missing=nil
local id=present and call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if id==nil then return end
if h==me or type(id)~="string" or id:upper()~=model:upper()then g.clear()return end
if borrowed and not owned(h)then forgetReturn()g.clear()return end
local gone=dead(h)
if gone then g.clear()return end
if gone~=false then return end
sandbox.guard(a,w.options,call,baseAim)
local was=a.needsAid
a.needsAid=people.downed(h,a)and ped("IS_PED_INCAPACITATED","h->b",h)==true
local retired=a.needsAid and not was and who.guardReturn
if a.needsAid and not was then
forgetReturn()
local pocket=if Extended then Extended.circumstances else require("./circumstances")
pocket.guardDown(w,who.uid,h,me,rt.car,call)
end
if a.aidCheck then
if w.t>=a.aidCheck then
a.aidCheck=nil
notify("Bodyguard","No recovery confirmed. Keep them safe.")
elseif not a.needsAid and nearby(a,6)and ped("IS_PED_INCAPACITATED","h->b",h)==false
and call("TASK::IS_PED_IN_WRITHE","h->b",h)==false then
a.aidCheck=nil
local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
local maximum=ped("GET_PED_MAX_HEALTH","h->i32",h)
if type(hp)=="number" and type(maximum)=="number" and hp>0 and hp<maximum/2 then
setHP(h,math.floor(maximum/2))
end
people.memory.aid(who)
rt.dirtyAt=w.t
notify("Bodyguard",name(who).." is back on their feet.")
end
elseif a.needsAid and not was and not a.usedAid and not a.warned then
a.warned=true
notify("Bodyguard",name(who).." is down. Move close and open Crew / Roster for first aid."..
(if retired then " Automatic return off." else ""))
elseif retired then
notify("Bodyguard",name(who).." is down. Automatic return turned off.")
end
if not a.needsAid and not a.aidCheck and not a.prone then repair(a)end
if a.playerHarm or(S.hostile and S.hostile(who.uid))then
a.awayHP,a.far=nil,nil
if a.window then closeWindow(a)end
return
end
if not a.needsAid and not a.aidCheck and not a.prone then orders(a)end
supply(a)
recall(a)
updateWindow(a)
return
end
if who and(not reserve(who)or(S.hostile and S.hostile(who.uid)))then
forgetReturn()
who=nil
notify("Bodyguard","No longer available for duty.")
end
if who and(me~=rt.me or not exists(me))then who=nil end
if not who and(not dir or dir:pending_count()==0)then g.clear()return end
dir=dir or NPC.Director.new({auto_cleanup_on_unload=false})
if not reply and dir:pending_count()==0 then
if rejoin and(rt.car or inVehicle(me,true)~=false)then return end
if call("STREAMING::HAS_MODEL_LOADED","u64->b",model)~=true then
if not stream then call("STREAMING::REQUEST_MODEL","u64->",model)stream=0 end
stream+=dt
if stream>=3.5 then fail("Model unavailable","Could not load their appearance. Call again.")end
return
end
retry-=dt
if retry>0 or placing then return end
local x,y,z,reason=spot(pass)
if not z then
pass+=1
retry=.32
if pass>=9 then
if rejoin then pass,retry=0,3 else fail("No free space / "..tostring(reason))end
end
return
end
pass,retry,stream=0,0,nil
dir:spawn_async({model=model,x=x,y=y,z=z,snap_ground=false,search_radius=2,
async_candidates=if rt.asyncCandidates or closest then candidates else nil,behavior="none",timeout_ms=3500},
function(h,err)reply={h,err}end)
end
if not reply then dir:tick(dt)end
if not reply then return end
local h,err=reply[1],reply[2]
if not who then g.clear()return end
if not h then
reply=nil
fail(err)return
end
reply.wait=if reply.wait then reply.wait+dt else 0
if reply.wait<(reply.poll or 0)then return end
reply.poll=reply.wait+.25
reply.deadline=2.5
if borrowed and(not freeReserve(h)
or people.recallReserve(who.uid)~=borrowed.original)then fail("Reserve unavailable")return end
if not owned(h)or not reply.askAt and enlisted(h)then dir:untrack(h)reply=nil fail("Occupied")return end
local gone=dead(h)
if gone then dir:untrack(h)reply=nil fail("Dead on arrival")return end
local ready,reason=false,"life check"
if gone==false then ready,reason=join(h,reply)end
if not ready then
if reply.wait>=reply.deadline then fail("Could not confirm "..reason,"Could not confirm a friendly escort. Try calling again.")end
return
end
actor={h=h,identity=who,ID=who.uid,rel=reply.rel,borrowed=borrowed~=nil,waiting=false,holdFire=false,defensive=false,owner=C.player,post="Bodyguard",model=model:upper(),crewSite=0,lastJob=w.jobs,
party=reply.party,repairAt=if not reply.party then w.t+12 else nil}
reply=nil
delay=.25
if rejoin then
actor.holdFire,actor.defensive=rejoin.holdFire,rejoin.defensive
elseif who.guardReturn==true and type(who.guardStance)=="number"
and who.guardStance>=0 and who.guardStance<=3 and who.guardStance%1==0 then
actor.holdFire=bit32.band(who.guardStance,1)~=0
actor.defensive=bit32.band(who.guardStance,2)~=0
end
actor.buddyOwner=me
if actor.holdFire or actor.defensive then blockEvents(actor,true)end
if not borrowed then
S.crew.dress(who,h,model,call,Ambient)
bonuses(h)
end
if rejoin then
local hp=call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
if type(hp)=="number" and hp>rejoin.hp then setHP(h,rejoin.hp)end
actor.usedAid,actor.warned,actor.lastJob=rejoin.usedAid,rejoin.warned,rejoin.lastJob
rejoin=nil
end
sandbox.guard(actor,w.options,call,baseAim)
people.guard(actor,false)
notify("Bodyguard",name(who).." joined you.")
end
return g
end
slots[1],slots[2]=slot(1),slot(2)

local function sync()
table.clear(guards)
for _,g in ipairs(slots)do
local a=g.actor()
if a then table.insert(guards,a)end
if g.id and not g.busy()then
byId[g.id]=nil
g.id=nil
end
end
rt.guard=guards[1]
if not next(byId)then
playerModel,standing,streak,sampleAt,low=nil,nil,nil,nil,nil
if created and ped("DOES_GROUP_EXIST","h->b",created)then
local n=buffer.create(4)
buffer.writei32(n,0,-1)
ped("GET_GROUP_SIZE","h,buf,buf->",created,buffer.create(4),n)
if buffer.readi32(n,0)==0 then ped("REMOVE_GROUP","h->",created)end
end
created=nil
end
end
function team.active(uid)
if uid~=nil then return if byId[uid]then uid else nil end
return if guards[1]then guards[1].ID else slots[1].id or slots[2].id
end
function team.actor(uid)
if uid==nil then return guards[1]end
local g=byId[uid]
return if g then g.actor()else nil
end
function team.count()
return(if slots[1].id then 1 else 0)+(if slots[2].id then 1 else 0)
end
function team.ids()
local result={}
for _,g in ipairs(slots)do if g.id then table.insert(result,g.id)end end
return result
end
function team.pending(uid)
if uid~=nil then return byId[uid]~=nil and not byId[uid].actor()end
return team.count()>#guards
end
function team.polling()
if team.pending()then return true end
for _,a in ipairs(guards)do if a.aidCheck or a.supply then return true end end
return false
end
function team.condition(uid)
local g=byId[uid or team.active()]
if g then return g.condition()end
end
function team.request(p,aid)
if not p or not p.uid then return false,"Choose someone in reserve." end
local g=byId[p.uid]
if not g then
if aid then return false,"Their condition changed." end
for _,free in ipairs(slots)do if not free.id then g=free break end end
if not g then return false,"Two bodyguards are already on duty." end
end
local ok,msg=g.request(p,aid)
if ok and not g.id then
g.id=p.uid
byId[p.uid]=g
if not playerModel then playerModel=currentModel(rt.me)end
end
sync()
return ok,msg
end
function team.window(uid)return windowStatus(team.actor(uid))end
function team.command(uid,cmd)
local g=byId[uid]
if not g then return false,"Bodyguard duty ended." end
return g.command(cmd)
end
function team.rebind(new)
if not playerModel or not exists(new)or dead(new)~=false or ped("IS_PED_A_PLAYER","h->b",new)~=true
or currentModel(new)~=playerModel then return false end
for _,a in ipairs(guards)do if a.h==new then return false end end
for _,g in ipairs(slots)do if g.id then g.rebind(new)end end
standing,low,streak,sampleAt=nil,nil,nil,nil
return true
end
function team.onContract()
for _,g in ipairs(slots)do if g.actor()then g.onContract()end end
end
function team.clear()
for _,g in ipairs(slots)do if g.id then g.clear()end end
sync()
end
function team.assists()
for _,g in ipairs(slots)do g.assists()end
end
function team.tick(dt)
if not next(byId)then return end
placing=false
local busy
for _,g in ipairs(slots)do if g.claiming()then busy=g break end end
for _,g in ipairs(slots)do
if g.id and(g.actor()or not busy or busy==g)then
local before=g.actor()
g.tick(dt)
if before~=g.actor()or not g.busy()then sync()end
if g.claiming()then busy=g end
end
end
end
return team
end
end)()

return{ink=Ink,sandbox=Sandbox,diagnostics=Diagnostics,duty=Duty,guardGear=GuardGear,species=Species,crewPanel=CrewPanel,given=GivenNames,bodyguard=Bodyguard,guide=Guide,campaigns=Campaigns,runs=Runs,life=Life,tactics=Tactics,huntPlans=HuntPlans,huntVehicles=HuntVehicles,streetContext=StreetContext,saveBudget=SaveBudget,vault=Vault,records=Records,archive=Archive,bonds=Bonds,circumstances=Circumstances,vehicles=Vehicles,lineage=Lineage}
