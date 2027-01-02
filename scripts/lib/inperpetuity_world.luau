local Extended=if type(vise)=="table" then require("inperpetuity_extended")else require("./inperpetuity_extended")
local import=require
local catalogs={
if type(vise)=="table" then require("inperpetuity_words")else import("./inperpetuity_words"),
if type(vise)=="table" then require("inperpetuity_stories")else import("./inperpetuity_stories"),
if type(vise)=="table" then require("inperpetuity_letters")else import("./inperpetuity_letters"),
}

local import=require
local Gameplay=if type(vise)=="table" then require("inperpetuity_gameplay")else import("./inperpetuity_gameplay")
local Upgrades=Gameplay.upgrades

local Mode=(function()
local Mode={}
local key="PerpetuityInterface1"
function Mode.new(db)
local m={}
function m.read()
if m.loaded then return m.classic end
local ok,data=pcall(db.get,key)
m.loaded=true
m.classic=ok and type(data)=="table" and data.layout=="classic"
return m.classic
end
function m.swap()
local classic=not m.read()
m.switched=true
local ok,saved=pcall(db.set,key,{layout=if classic then "classic" else "experimental"})
m.classic=classic
m.problem=if ok and saved==true then nil else "Layout changed for this session only."
end
function m.recover()
if not m.classic and not m.switched then return end
m.classic=not m.read()
m.switched=false
m.problem="Menu draw failed. Using the other layout this session."
end
function m.shortcut(input,pad,ui)
local code=if pad.key==48 then "F2" else 48
local keyTap=input.just_pressed(code)
local held=keyTap or input.is_down(code)
local lift=pad.pressed("Y")
local hit=lift and not m.chord
local tapped=keyTap and not m.key
m.key,m.chord=held,lift or pad.down("Y")
if ui.binding or ui.naming or(ui.crewWall and ui.crewWall.capture)then return false end
if tapped and(input.is_down(17)or input.is_down(18))then return false end
if tapped or hit then
ui.gamepad=not tapped
return true
end
return false
end
function m.decorate(v,ui,pad)
v.switchKey=if ui.gamepad then pad.labels().switch elseif pad.key==48 then "F2" else "0"
v.switchError=m.problem
v.classic=ui.classic
if ui.binding or ui.naming or(ui.crewWall and ui.crewWall.capture)then v.switchKey=nil end
return v
end
return m
end
return Mode
end)()

local Controller=(function()
return function(input,cfg,call,log,events)
local c={key=cfg.key,keyName=cfg.key}
local held,wait,neutral,first,age=nil,0,false,nil,0
local directions={"DPAD_LEFT","DPAD_RIGHT","DPAD_UP","DPAD_DOWN"}
local xbox={accept="A",back="B",tabs="LB / RB",ask="X",switch="Y",stick="RS"}
local playstation={accept="Cross",back="Circle",tabs="L1 / R1",ask="Square",switch="Triangle",stick="R3"}
local nintendo={accept="B",back="A",tabs="L / R",ask="Y",switch="X",stick="RS"}
local generic={accept="A/Cross",back="B/Circle",tabs="L1/R1",switch="Y/Triangle",stick="R3"}
local aliases={
DPAD_UP={0x911CB09E,0x0DC15ADD,0x6319DB71,0x8CFFE0A1,0x9CA97399},
DPAD_DOWN={0x4403F97F,0xB1DA5574,0x05CA7C52,0x78114AB3,0x63898D36},
DPAD_LEFT={0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,0x06C089D4},
DPAD_RIGHT={0x65F9EC5B,0x82A9B758,0xDEB34313,0x5BDBE841},
A={0x43DBF61F,0x37933367,0xC7B5340A},
B={0x308588E6,0x22A3B800,0x156F7119},
X={0xFBD7B3E6,0xA4DB0458,0x6DB8C62F},
Y={0xD596CFB0,0x771D6E13,0x7C0162C0},
LB={0xCBD5B26E,0xE624C062,0xE885EF16},
RB={0x110AD1D2,0x91E9231C,0x17BEC168},
RS={0x89EA3FA5,0xD04E9FE2,0x9959A6F0},
LT={0x2B314A1E,0xF84FA74F,0xF8982F00,0xC13A6564},
}
local down,edge,seen,keys,muted,pulse={},{},{},{},{},{}
local bits={A=1,B=2,LB=4,RB=8,DPAD_UP=16,DPAD_DOWN=32,DPAD_LEFT=64,DPAD_RIGHT=128,RS=256,LT=512}
local queryTap=false
local watching,renew,ttl,mask,pending,coverage=false,0,0,0,0,0
local sticks,analogOnly
local function forget()
ttl=0 mask=0 pending=0 coverage=0 queryTap=false sticks=nil
end
if events and events.on and events.emit then
events.on("inperpetuity.pad.cross",function(msg)
if not watching or type(msg)~="table" or type(msg.down)~="boolean" then return end
if(msg.drive==true)~=(watching=="drive")then return end
local full=type(msg.nav)=="number"
if msg.query and watching~="query" then return end
if watching=="query" then
if not full then return end
coverage=if msg.query then 640 else 128
else
coverage=if not full then 1 elseif watching=="drive" then 288 else 511
end
if analogOnly then coverage=0 end
if watching=="menu" and type(msg.lx)=="number" and type(msg.ly)=="number" and type(msg.ry)=="number"
and math.abs(msg.lx)<=1000 and math.abs(msg.ly)<=1000 and math.abs(msg.ry)<=1000 then
sticks=msg
else sticks=nil end
local current=if full then bit32.band(msg.nav,coverage)elseif msg.down then 1 else 0
if ttl>0 then
if current==640 and mask~=640 then queryTap=true end
pending=bit32.bor(pending,bit32.band(current,bit32.bnot(mask)))
else
for key,flag in pairs(bits)do
if bit32.btest(current,flag)then muted[key]=true end
end
end
mask=current
ttl=.8
end)
end
function c.listen(menu,dt,car,ask)
if not events or not events.emit or not input.pad_connected then return end
local want=false
local connected=input.pad_connected()
local fallback=menu and connected and input.pad_backend and input.pad_backend()=="gameinput"
if fallback then want="menu"
elseif(menu or(car and cfg.padOpen)or ask)and not connected then
want=if menu then "menu" elseif car and cfg.padOpen then "drive" else "query"
end
renew-=dt or 0
ttl=math.max(0,ttl-(dt or 0))
if ttl==0 or want~=watching or analogOnly~=fallback then forget()end
analogOnly=fallback
if want~=watching or(want and renew<=0)then
watching=want renew=.4
pcall(events.emit,"inperpetuity.pad.watch",{active=want~=false,drive=if want=="drive" then true else nil,query=if want=="query" then true else nil})
end
end
local mirrors={A="ENTER",B="BACKSPACE",DPAD_UP="UP",DPAD_DOWN="DOWN",DPAD_LEFT="LEFT",DPAD_RIGHT="RIGHT",RB="Q"}
local wasd={DPAD_LEFT="A",DPAD_RIGHT="D",DPAD_UP="W",DPAD_DOWN="S"}
local fromGame={}
local driving={
DPAD_DOWN={0x0F39B3D4,0x972F8D1E},
RS={0xCAE9B017,0x7DA48D2A},
}
local function sample(b,limit,car)
local raw=input.pad_is_down(b)
local state=raw
local src=if car then "VISE vehicle" else "VISE"
local bit=bits[b]
local direct=ttl>0 and bit and bit32.btest(coverage,bit)and not raw
if direct then
src=if car then "DualSense vehicle" else "DualSense"
state=bit32.btest(mask,bit)
elseif not raw then
for i,h in ipairs(aliases[b])do
if limit and i>limit then break end
if call("0x6A8DA5B50C5DE432","i32,u32->b",0,h)==true then
state=true src=if car then "GTA vehicle "..i else "GTA" break
end
end
if car and not state then
for i,h in ipairs(driving[b])do
if call("0x6A8DA5B50C5DE432","i32,u32->b",0,h)==true then
state=true src="Vehicle action "..i break
end
end
if not state then
local value=call("0x13ADF63AA47B2F63","i32,u32->f32",0,aliases[b][2])
state=type(value)=="number" and value>.55
src="Vehicle script"
end
end
end
local k=mirrors[b]
local key=k and(input.is_down(k)or input.just_pressed(k))
local letter=not limit and wasd[b]
if letter and not raw then key=key or input.is_down(letter)or input.just_pressed(letter)end
if b=="DPAD_RIGHT" or(b=="RB" and not raw)then key=key or input.is_down("E")or input.just_pressed("E")end
if not raw then
if b=="A" then key=key or input.is_down("SPACE")or input.just_pressed("SPACE")end
if b=="LB" then key=key or input.is_down("Q")or input.just_pressed("Q")end
end
local tapped=input.pad_just_pressed(b)
fromGame[b]=not raw and not tapped and not direct
if direct then
tapped=bit32.btest(pending,bit)
pending=bit32.band(pending,bit32.bnot(bit))
muted[b]=state and not tapped and muted[b]
edge[b]=tapped
else
muted[b]=state and(key or keys[b]or muted[b]or(not raw and pulse[b]))
edge[b]=(state or tapped)and not down[b]and not muted[b]
end
pulse[b]=tapped and not state
keys[b]=key
down[b]=state
if edge[b]and not seen[src..b]then
seen[src..b]=true
log("Pad "..src.." / "..b.." / "..tostring(input.pad_type and input.pad_type()))
end
end
local x,y,ry,vehicle=0,0,0,false
local virtualX,virtualY=0,0
function c.virtualCursor()return virtualX,virtualY end
local panGate,zoomGate,zoomDir,zoomWait=false,false,0,0
local function axis(v)
return if type(v)=="number" and v==v then math.clamp(v,-1,1)else 0
end
local function active(b)
return edge[b]or(down[b]and not muted[b])
end
local function directionHeld()
if x*x+y*y>.09 then return true end
for _,b in ipairs(directions)do if active(b)then return true end end
return false
end
local function zoomHeld()
return math.abs(ry)>.30 or active("LB")or active("RB")
end
function c.hasSticks()
return sticks~=nil or input.pad_axis~=nil and(not input.pad_connected or input.pad_connected())
end
function c.sample(menu,car,dt,ask)
vehicle=not not car
virtualX,virtualY=0,0
c.listen(menu,dt,car,ask)
if not menu then
if cfg.padOpen then sample("DPAD_DOWN",3,car)sample("RS",nil,car)end
sample("LT")
if down.LT or watching=="query" then sample("DPAD_RIGHT",3)else down.DPAD_RIGHT=false edge.DPAD_RIGHT=false end
return
end
local arrows=keys.DPAD_UP or keys.DPAD_DOWN or keys.DPAD_LEFT or keys.DPAD_RIGHT
for b in pairs(aliases)do sample(b)end
x=axis(input.pad_axis and input.pad_axis("LX"))
y=-axis(input.pad_axis and input.pad_axis("LY"))
ry=axis(input.pad_axis and input.pad_axis("RY"))
if input.pad_axis and input.pad_name and input.pad_name()=="VISE Virtual Controller" then
virtualX,virtualY=axis(input.pad_axis("RX")),-ry
ry=0
end
if sticks then
if x*x+y*y<=.0625 then x,y=sticks.lx/1000,-sticks.ly/1000 end
if math.abs(ry)<=.25 then ry=sticks.ry/1000 end
end
if x*x+y*y<=.09 and not(arrows or keys.DPAD_UP or keys.DPAD_DOWN or keys.DPAD_LEFT or keys.DPAD_RIGHT)then
x=axis(call("0xACD84A9C13C36472","i32,u32->f32",0,0x1F8EEF84))
y=axis(call("0xACD84A9C13C36472","i32,u32->f32",0,0x5418D8AB))
end
if x*x+y*y>.09 then
for _,b in ipairs(directions)do
if fromGame[b]and down[b]then muted[b]=true edge[b]=false end
end
end
if panGate and not directionHeld()then panGate=false end
if zoomGate and not zoomHeld()then zoomGate=false end
end
function c.question()
local hit=queryTap or(down.LT and edge.DPAD_RIGHT)
queryTap=false
return hit
end
function c.help()
sample("DPAD_LEFT",3)
return edge.DPAD_LEFT
end
function c.pressed(b)return edge[b]end
function c.down(b)return down[b]or input.pad_is_down(b)end
function c.labels()
local kind=if input.pad_type then input.pad_type()else nil
if ttl>0 or kind=="dualsense" or kind=="dualshock" then return playstation end
if kind=="none" or kind=="unknown" or not kind then return generic end
return if kind=="nintendo" then nintendo else xbox
end
function c.opener()
if not cfg.padOpen then return c.keyName end
local chord=c.labels().stick.." + D-pad Down"
if input.pad_connected and input.pad_connected()then return chord end
return chord.."   /   "..c.keyName
end
function c.openHint()
return "Press "..c.opener():gsub("   /   "," or ").." to open."
end
local names={[4]="Middle mouse",[5]="Mouse 4",[6]="Mouse 5",[8]="Backspace",[9]="Tab",
[13]="Enter",[16]="Shift",[17]="Ctrl",[18]="Alt",[19]="Pause",[20]="Caps Lock",
[32]="Space",[33]="Page Up",[34]="Page Down",[35]="End",[36]="Home",
[37]="Left",[38]="Up",[39]="Right",[40]="Down",[44]="Print Screen",[45]="Insert",
[46]="Delete",[106]="Num *",[107]="Num +",[109]="Num -",[110]="Num .",[111]="Num /",
[144]="Num Lock",[145]="Scroll Lock",[186]=";",[187]="=",[188]=",",[189]="-",
[190]=".",[191]="/",[192]="`",[219]="[",[220]="\\",[221]="]",[222]="'",[226]="OEM 102"}
for i=48,90 do if i<=57 or i>=65 then names[i]=string.char(i)end end
for i=96,105 do names[i]="Num "..(i-96)end
for i=112,135 do names[i]="F"..(i-111)end
local codes={}
for vk,name in pairs(names)do
codes[name]=if vk==33 or vk==34 or vk>=112 and vk<=123 or vk>=48 and vk<=90
then name:upper():gsub(" ","")else vk
end
function c.arm()
local held={}
for name,code in pairs(codes)do
if input.is_down(code)then held[name]=true end
end
return held
end
function c.capture(held)
if input.just_pressed(27)or input.just_pressed("RMB")or c.pressed("B")then return false end
for name,code in pairs(codes)do
local down=input.is_down(code)
if held[name]then
if not down then held[name]=nil end
elseif down or input.just_pressed(code)then return name end
end
return nil
end
local waiting=false
function c.bind(key,notices)
c.keyName=if codes[key]then key else cfg.key
c.key=codes[c.keyName]or cfg.key
waiting=input.is_down(c.key)
for _,n in ipairs(notices or{})do
if n.title=="Perpetuity loaded" then n.body=c.openHint()
elseif n.title=="New message from "..cfg.broker then n.shortcut=c.opener()end
end
return c.keyName
end
function c.keyPressed()
local was=waiting
waiting=input.is_down(c.key)
local edge=input.just_pressed(c.key)
return not was and(edge or waiting)
end
function c.reset()
first=nil held=nil neutral=false
panGate=false zoomGate=false zoomDir=0 zoomWait=0
end
function c.open(dt)
if not cfg.padOpen then return false end
if active("LB")or active("RB")then first=nil age=0 return false end
local a,b="DPAD_DOWN","RS"
local left,right=edge[a],edge[b]
age+=dt
if first and(age>(if first==b and not vehicle then .8 else .18)or not down[first])then first=nil end
if(left and right)or(first==a and right)or(first==b and left)then
c.reset()
return true
end
if left or right then first=if left then a else b age=0 end
return false
end
local pointed
function c.gate()
pointed=nil
held=nil
neutral=directionHeld()
panGate=neutral
zoomGate=zoomHeld()
zoomDir=0 zoomWait=0
end
function c.aim()
if panGate then return 0,0,false end
if x*x+y*y>.31 then return x,y,true end
local dx=if edge.DPAD_LEFT then -1 elseif edge.DPAD_RIGHT then 1 else 0
local dy=if edge.DPAD_UP then -1 elseif edge.DPAD_DOWN then 1 else 0
return dx,dy,false
end
function c.pointer(continuous)
local len=math.sqrt(x*x+y*y)
if(panGate and not continuous)or len<=.25 or keys.DPAD_UP or keys.DPAD_DOWN or keys.DPAD_LEFT or keys.DPAD_RIGHT then return 0,0 end
local s=math.min(1,(len-.25)/.75)^1.45/len
return x*s,y*s
end
function c.zoomAxis()
return math.sign(ry)*math.max(0,(math.abs(ry)-.25)/.75)
end
function c.mapMove()
if panGate then return 0,0 end
local dx=(if active("DPAD_RIGHT")then 1 else 0)-(if active("DPAD_LEFT")then 1 else 0)
local dy=(if active("DPAD_DOWN")then 1 else 0)-(if active("DPAD_UP")then 1 else 0)
if dx~=0 or dy~=0 then
local len=math.sqrt(dx*dx+dy*dy)
return dx/len,dy/len
end
local len=math.sqrt(x*x+y*y)
if len<=.30 then return 0,0 end
local scale=math.min(1,(len-.30)/.70)/len
return x*scale,y*scale
end
function c.mapZoom(dt,stickOnly)
if zoomGate then return 0 end
local up,dn=active("RB"),active("LB")
local dir=0
if not stickOnly and(up or dn)then
if up~=dn then dir=if up then 1 else -1 end
elseif math.abs(ry)>=.58 or ry*zoomDir>.30 then dir=math.sign(ry)end
if dir==0 then zoomDir=0 return 0 end
if dir~=zoomDir or edge.RB or edge.LB then
zoomDir=dir zoomWait=.36
return dir
end
zoomWait-=dt
if zoomWait<=0 then zoomWait=.16 return dir end
return 0
end
function c.point()
local dx=if edge.DPAD_LEFT then -1 elseif edge.DPAD_RIGHT then 1 else 0
local dy=if edge.DPAD_UP then -1 elseif edge.DPAD_DOWN then 1 else 0
if dx~=0 or dy~=0 then
if dx==0 then dx=if active("DPAD_LEFT")then -1 elseif active("DPAD_RIGHT")then 1 else 0 end
if dy==0 then dy=if active("DPAD_UP")then -1 elseif active("DPAD_DOWN")then 1 else 0 end
return dx,dy,false
end
local length=x*x+y*y
if length<.12 then neutral=false pointed=nil return 0,0,false end
if neutral or length<.34 then return 0,0,false end
local ax,ay=math.abs(x),math.abs(y)
local ratio=.40
if pointed then ratio=if math.abs(pointed)==1 or math.abs(pointed)==3 then .47 else .33 end
if math.min(ax,ay)>ratio*math.max(ax,ay)then dx=math.sign(x)dy=math.sign(y)
elseif ax>ay then dx=math.sign(x)else dy=math.sign(y)end
local key=dx*3+dy
if key==pointed then return 0,0,false end
pointed=key
return dx,dy,true
end
function c.move(dt,repeatX,repeatY)
local dx,dy,fresh,turned=0,0,false,false
for i,b in ipairs(directions)do
if edge[b]then
fresh=true
dx=if i==1 then -1 elseif i==2 then 1 else 0
dy=if i==3 then -1 elseif i==4 then 1 else 0
break
end
end
if not fresh then
if down.DPAD_LEFT and not muted.DPAD_LEFT then dx=-1
elseif down.DPAD_RIGHT and not muted.DPAD_RIGHT then dx=1
elseif down.DPAD_UP and not muted.DPAD_UP then dy=-1
elseif down.DPAD_DOWN and not muted.DPAD_DOWN then dy=1
else
local ax,ay=math.abs(x),math.abs(y)
if math.max(ax,ay)>(if held or neutral then .30 else .58)then
if ax>ay then dx=math.sign(x)else dy=math.sign(y)end
turned=held and((dx~=0 and math.abs(held)==2)or(dy~=0 and math.abs(held)==1))
and math.max(ax,ay)>.58 and math.abs(ax-ay)>.25
end
end
end
if dx==0 and dy==0 then held=nil neutral=false return 0,0 end
if neutral and not fresh then return 0,0 end
neutral=false
local dir=2*dy+dx
if fresh or not held or dir==-held or turned then
held=dir wait=.36
return dx,dy
end
if dir~=held then return 0,0 end
wait-=dt
if wait<=0 and((dx~=0 and repeatX)or(dy~=0 and repeatY))then
wait=.115
return dx,dy
end
return 0,0
end
return c
end
end)()

local Locale=(function()
local L={code="en"}
local words,stories,letters=catalogs[1],catalogs[2],catalogs[3].entries or catalogs[3]
local lengths=catalogs[3].lengths or{}
local slot=nil
local protected,cache={},{}
local cached=0
local Lang,tongue
local own={de=2,pt=5}
local function entry(s)
return(if#s<38 then words[s]else stories[s])or letters[s]
end
local function reset()
table.clear(cache)
cached=0
end
function L.protect(name)
if type(name)=="string" and#name>0 and not protected[name]then
protected[name]=true
end
end
function L.select(lang,C)
L.own=own[lang]
if L.own and not Lang then
Lang=require(if type(vise)=="table" then "inperpetuity_lang" else "./inperpetuity_lang")
Lang.keep=protected
end
if Lang then Lang.set(L.own or 1)end
tongue=lang
local code=if lang=="fr" or lang=="es" then lang else "en"
L.code=if L.own then lang..Lang.version else code
slot=if code=="fr" then 1 elseif code=="es" then 2 else nil
reset()
table.clear(protected)
if C then
for _,site in ipairs(C.sites)do
L.protect(site.label)L.protect(site.storefront)
end
for id,g in pairs(C.groups)do
if id~="Vacant" and id~="Independent" and g.label~="Your crew" then L.protect(g.label)end
end
end
end
function L.step()
if not L.own then return end
if Lang.step()then L.again=true end
L.code=tongue..Lang.version
end
function L.label(s)
local t=L.text(s)
if L.own and Lang.wait then L.again=true end
return t
end
function L.text(s)
if L.own then return if protected[s]then s else Lang.text(s)end
if not slot or type(s)~="string" or s=="" or protected[s]then return s end
local pair=entry(s)
if pair then return pair[slot]end
local known=cache[s]
if known then return known end
if not s:find("%a")or#s>1800 then return s end
local i,last,parts=1,1,{}
while i<=#s do
local a,b,word=s:find("([%a][%w']*)",i)
if not a then break end
i=b+1
local bucket=lengths[word]
if not bucket or(a>1 and s:sub(a-1,a-1):find("[%w_\128-\255]"))then continue end
for _,length in ipairs(bucket)do
local stop=a+length
if stop>#s+1 then continue end
local k=s:sub(a,stop-1)
local translation=entry(k)
if not translation then continue end
if k:sub(-1):find("%w")and s:sub(stop,stop):find("[%w_\128-\255]")then continue end
table.insert(parts,s:sub(last,a-1))
table.insert(parts,translation[slot])
i=stop last=i
break
end
end
table.insert(parts,s:sub(last))
local result=table.concat(parts)
if cached>=1200 then reset()end
cache[s]=result cached+=1
return result
end
return L
end)()

local Figure=(function()
local F={}
local tags={
0x8133DE19,0xE07293B0,0x2B3FA955,0x5F057D66,0x34C53E77,
0x3363E579,0x052EA8FA,0xA49BBD43,0x0295D8F8,0xB409B89D,0xB35ABA83,
0x3314F242,0xAF6F89C0,0x3EC3BB37,0x7E92B994,0x364E7F26,0xD1BD2D01,0xAFCE3373,0xC5AE0503,
0x405767FB,0x501587A3,
}
local old={11816,24816,24818,39317,31086,45509,61163,18905,40269,28252,57005,58271,63931,14201,2108,51826,36864,52301,20781}
local extra={}
local function hash(name)
local n=0
for c in("skel_"..name):gmatch(".")do
n+=c:byte()n+=bit32.lshift(n,10)n=bit32.bxor(n,bit32.rshift(n,6))
end
n+=bit32.lshift(n,3)n=bit32.bxor(n,bit32.rshift(n,11))
return bit32.band(n+bit32.lshift(n,15),0xffffffff)
end
local function parts(region,title,keys,legacy)
local info={region,title}
for key in keys:gmatch("%S+")do extra[hash(key)]=info end
for _,id in ipairs(legacy or{})do extra[id]=info end
end
parts("Head","Neck","neck0 neck2 neck3 neck_1 neck_2")
parts("Torso","Lower spine","spine_root spine0",{57597,23553})
parts("Torso","Mid spine","spine2",{24817})
parts("Torso","Upper spine","spine4 spine5 spine6")
parts("Tail","Tail","tail1 tail2 tail3")
for i,side in ipairs({"Left","Right"})do
local k=if i==1 then "l_" else "r_"
parts(side.." arm",side.." clavicle",k.."clavicle",{if i==1 then 64729 else 10706})
for n=0,4 do
local f=k.."finger"..n
parts(side.." arm",side.." "..({"thumb","index finger","middle finger","ring finger","little finger"})[n+1],f.."0 "..f.."1 "..f.."2")
end
end
function F.region(id)
return extra[id]and extra[id][1]
end
local function joint(id)
if not id then return end
return table.find(tags,id)or table.find(old,id)
end
local rigs={}
local function family(r,words)
for name in words:gmatch("%S+")do rigs[name]=r end
end
family("mammal","Armadillo Bear Boar Bobcat Cat Cattle Chimpanzee Coyote Deer Dog Fox Goat Horse Macaque Monkey Mouse Muskrat Nutria Opossum Otter Panther Pig Rabbit Raccoon Rat Sheep Skunk Squirrel Tiger")
family("reptile","Caiman Crocodile Alligator Iguana Monitor")
family("shell","Tortoise Turtle")
family("frog","Frog Toad")
family("wing","Anhinga Bat Bird Caracara Cardinal Chickadee Chicken Cockatoo Cormorant Crane Crow Dodo Dove Duck Eagle Egret Falcon Finch Flamingo Frigatebird Gallinule Gannet Goose Gull Hawk Heron Ibis Jay Killdeer Loon Mockingbird Oriole Osprey Owl Parakeet Parrot Peafowl Pelican Pigeon Robin Sanderling Sandpiper Sparrow Spoonbill Stork Swan Tern Turkey TurkeyHen Vulture Woodpecker")
family("fin","Dolphin Whale Manatee Shark")
family("ray","Ray Stingray")
family("long","Snake Eel")
family("fish","Barracuda Bass Bluegill Carp Catfish Chubsucker Cobia Damselfish Dolphinfish Drum Fish Frankenfish Gar Grouper Grunt Herring Hogfish Jack Lionfish Mackerel Parrotfish Permit Pickeral Porgy Sailfish Snapper Snook Spadefish Sunfish Swordfish Tarpon Tuna")
family("crab","Crab Lobster Crawfish")
family("insect","Tarantula Fly")
family("bell","Jellyfish")
local aliases={}
for name in pairs(rigs)do aliases[name:lower()]=name end
local labels=[[
Frog:american bullfrog|southern leopard frog|american green tree frog|bullfrog|pig frog
Toad:cane toad|southern toad
Caracara:northern crested caracara
Cardinal:northern cardinal
Chickadee:carolina chickadee
Cockatoo:yellow-crested cockatoo
Cormorant:double-crested cormorant
Crane:whooping crane
Crow:american crow
Duck:mottled duck|mutated duck|american pekin duck|rare colored duck
Eagle:bald eagle|golden eagle
Egret:great egret
Falcon:american peregrine falcon
Finch:american goldfinch|house finch
Flamingo:american flamingo
Frigatebird:magnificent frigatebird
Gallinule:american purple gallinule
Gannet:northern gannet
Goose:canada goose
Gull:american herring gull|laughing gull|mutated gull
Hawk:red-shouldered hawk|eastern red-tailed hawk
Heron:great blue heron|tricolored heron
Ibis:glossy ibis|american white ibis
Jay:florida blue jay|florida scrub jay
Loon:common loon
Oriole:baltimore oriole|spot-breasted oriole|orchard oriole
Osprey:western osprey
Owl:american barn owl|eastern great horned owl
Parakeet:monk parakeet
Parrot:red-crowned amazon|blue-and-yellow macaw|scarlet macaw
Dove:party dove
Peafowl:indian peafowl
Pelican:eastern brown pelican|mutated pelican|american white pelican
Pigeon:rock pigeon
Robin:american robin
Sandpiper:spotted sandpiper
Spoonbill:roseate spoonbill
Stork:wood stork
Swan:trumpeter swan
Tern:caspian tern
Vulture:black vulture|turkey vulture
Woodpecker:red-cockaded woodpecker|red-bellied woodpecker
Bear:american black bear|legendary bear|polar bear
Boar:legendary boar|rare spotted boar|wild boar
Bobcat:florida bobcat|rare black bobcat
Chimpanzee:western chimpanzee
Coyote:legendary coyote
Fox:gray fox|legendary fox|rare black fox|rare golden fox|american red fox
Goat:alpine goat
Horse:quarter horse
Macaque:rhesus macaque
Monkey:white-headed capuchin
Mouse:house mouse
Muskrat:round-tailed muskrat
Opossum:virginia opossum
Otter:north american river otter
Panther:black panther|florida panther|legendary panther|rare southern black panther
Pig:american yorkshire pig
Rabbit:eastern cottontail|marsh rabbit
Raccoon:northern raccoon
Rat:brown rat
Sheep:gulf coast sheep
Skunk:eastern spotted skunk
Tiger:bengal tiger
Mockingbird:northern mockingbird
Sparrow:house sparrow
Turkey:leonida wild tom|leonida wild turkey|florida wild turkey|florida wild tom|wild turkey|wild tom
TurkeyHen:leonida wild hen|florida wild hen|turkey hen|wild turkey hen
Chicken:hen|wild hen|domestic hen|domestic chicken|rooster|cubalaya chicken|leghorn chicken|cubalaya hen|leghorn hen
Cat:bombay|domestic cat|feral cat|american shorthair cat|american shorthair
Crab:florida stone crab|cuban land crab|blue land crab
Crawfish:louisiana crawfish|crayfish
Lobster:caribbean spiny lobster|spiny lobster
Tarantula:red-knee tarantula|red-kneed tarantula
Fly:blow fly|blowfly
Barracuda:great barracuda
Bass:largemouth bass|rock sea bass|striped bass
Carp:koi
Catfish:channel catfish
Chubsucker:lake chubsucker
Damselfish:yellowtail damselfish
Dolphinfish:mahi-mahi
Drum:black drum
Eel:american eel|green moray|spotted moray
Fish:salt fish|sugar fish
Gar:florida gar
Grouper:black grouper|atlantic goliath grouper|tiger grouper
Grunt:bluestriped grunt
Herring:atlantic thread herring
Jack:greater amberjack
Jellyfish:portuguese man o' war|moon jellyfish
Lionfish:red lionfish
Mackerel:atlantic spanish mackerel
Parrotfish:stoplight parrotfish
Pickeral:redfin pickerel
Porgy:littlehead porgy
Ray:spotted eagle ray|giant oceanic manta ray|southern eagle ray
Sailfish:atlantic sailfish
Shark:blacktip shark|bull shark|great hammerhead shark|nurse shark|tiger shark|hammerhead shark|great white shark
Snapper:northern red snapper|yellowtail snapper
Snook:common snook
Spadefish:atlantic spadefish
Stingray:atlantic stingray
Sunfish:redbreast sunfish
Swordfish:north atlantic swordfish
Tarpon:atlantic tarpon
Tuna:atlantic bluefin tuna|yellowfin tuna
Armadillo:nine-banded armadillo
Bat:big brown bat
Cattle:runaway cow|cow|holstein cattle
Deer:legendary deer|white-tailed deer|rare pileated deer
Dog:boxer|carolina dog|catahoula cur|american foxhound|belgian malinois|doberman pinscher|labrador retriever|rottweiler|german shepherd|american pit bull terrier|chihuahua|stray dog|pit bull|pitbull|pit bull terrier|doberman|labrador|malinois|german shepherd dog|french bulldog|border collie|yorkshire terrier|standard poodle|maltese|foxhound|dachshund|australian shepherd
Dolphin:short-beaked common dolphin|bottlenose dolphin|common bottlenose dolphin
Manatee:florida manatee
Squirrel:eastern gray squirrel
Whale:orca|sperm whale|humpback whale
Alligator:american alligator|legendary alligator|two-headed alligator|gator
Caiman:spectacled caiman
Crocodile:american crocodile|legendary crocodile|mutated crocodile
Iguana:green iguana|rare blue iguana|rare red iguana
Monitor:nile monitor
Snake:eastern coral snake|florida cottonmouth|florida kingsnake|burmese python|eastern diamondback rattlesnake|cottonmouth|corn snake|rattlesnake|python
Tortoise:bedazzled tortoise|gopher tortoise
Turtle:florida box turtle|florida snapping turtle|florida softshell turtle|green sea turtle
]]
for key,words in labels:gmatch("(%a+):([^\n\r]+)")do
for word in words:gmatch("[^|]+")do aliases[word]=key end
end
local modifiers={juvenile=true,young=true,hatchling=true,baby=true,adult=true,subadult=true,male=true,female=true}
local function species(name)
if type(name)~="string" then return end
if rigs[name]then return name end
local label=name:lower()
local key=label:gsub("%s*%b()",""):gsub("%s+"," "):match("^%s*(.-)%s*$"):gsub(" #%d+$",""):gsub(" %d+$",""):gsub(",%s*stray$","")
for _=1,2 do
local prefix,rest=key:match("^(%a+) (.+)$")
if not modifiers[prefix]then break end
key=rest
end
local kind=aliases[key]or aliases[(key:gsub("^leonida ","florida "))]
if not kind then
local base=key:gsub("^leonida ","florida ")
for _,word in ipairs({"albino","leucistic","melanistic","white","black","piebald","golden","rare","mutated","legendary"})do
base=base:gsub("%f[%a]"..word.." ","")
if aliases[base]then kind=aliases[base]break end
end
end
if kind=="Turkey" and label:find("female",1,true)then return "TurkeyHen" end
return kind
end
function F.subject(p)
if p.owner~="Animal" then return false end
return if rigs[p.rig]and species(p.name)~=p.rig then p.rig else p.name
end
F.species=species
function F.supports(name)
return rigs[species(name)]~=nil
end
local function v(x,y,z)return{x,y,z}end
local function diff(a,b)return v(a[1]-b[1],a[2]-b[2],a[3]-b[3])end
local function shift(a,b,t)return v(a[1]+b[1]*t,a[2]+b[2]*t,a[3]+b[3]*t)end
local function cross(a,b)
return v(a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1])
end
local function len(a)return math.sqrt(a[1]^2+a[2]^2+a[3]^2)end
local function unit(a)
local n=math.max(.0001,len(a))
return v(a[1]/n,a[2]/n,a[3]/n)
end
local function mid(a,b)return shift(a,diff(b,a),.5)end
local function number(x)return type(x)=="number" and math.abs(x)<50000 end
local function d2(a,b)
return(a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2
end
local function valid(p,animal)
if not(p[1]and p[5])then return false end
local span=d2(p[1],p[5])
if span<.04^2 or span>(animal and 6^2 or 1.55^2)then return false end
if animal then return true end
local n=0
for i in pairs(p)do if i<=21 then n+=1 end end
if n<15 or span<.18^2 then return false end
for _,i in ipairs({1,3,5,6,7,8,9,10,11,12,13,14,16,17,18})do
if not p[i]then return false end
end
for _,i in ipairs({6,7,9,10,12,13,16,17})do
local d=d2(p[i],p[i+1])
if d<.065^2 or d>.87^2 then return false end
end
return true
end
local function resolve(call,h,i,id)
local raw=id or tags[i]
local tag=if raw>=0x80000000 then raw-0x100000000 else raw
local index=call("PED::GET_PED_BONE_INDEX","h,i32->i32",h,tag)
if not id and(not number(index)or index<0)and old[i]then
tag=old[i]
index=call("PED::GET_PED_BONE_INDEX","h,i32->i32",h,tag)
end
if number(index)and index>=0 and index<4096 then return tag,index end
end
local function bindingFor(h,a)
local b=a and a.poseBinding
if not b then return end
if b.h==h and b.model==a.model and a.identity and b.uid==a.identity.uid then return b end
a.poseBinding=nil
end
function F.lying(call,h,x,y,z,talk,actor)
local binding=bindingFor(h,actor)
local function joint(i)
local tag=if binding then binding[i]else resolve(call,h,i)
if not tag then return end
local a,b,c=call("PED::GET_PED_BONE_COORDS","h,i32,v3->v3",h,tag,0,0,0)
if number(a)and number(b)and number(c)and(a-x)^2+(b-y)^2+(c-z)^2<9 then return v(a,b,c)end
end
local hips,head=joint(1),joint(5)
local span=hips and head and math.sqrt(d2(head,hips))
if not span or span<.3 or span>1.3 then
if binding then
actor.poseBinding=nil
return F.lying(call,h,x,y,z,talk)
end
return
end
if math.abs(head[3]-hips[3])>.6*span then return false end
local function flat(foot)
if not foot or d2(foot,hips)<.15^2 then return end
return math.abs(hips[3]-foot[3])<.45 and math.abs(head[3]-foot[3])<.65
end
local left=joint(14)
if binding and(not left or d2(left,hips)<.15^2)then
actor.poseBinding=nil
return F.lying(call,h,x,y,z,talk)
end
if talk then return flat(left)or flat(joint(18))end
return flat(left or joint(18))
end
local function packed(i,p)
return string.format("%d,%d,%d,%d",i,math.round(p[1]*1000),math.round(p[2]*1000),math.round(p[3]*1000))
end
local function between(p,id)
local key=extra[id]and extra[id][2]
if key=="Mid spine" and p[2]and p[3]then return mid(p[2],p[3])end
if key=="Lower spine" and p[2]then return mid(p[1],p[2])end
if key=="Upper spine" and p[3]then return mid(p[3],p[4]or p[5])end
if key=="Neck" and p[4]then return mid(p[4],p[5])end
end
function F.capture(call,h,animal,source,x,y,z,impact,actor)
if not(number(x)and number(y)and number(z))then return end
impact=impact or(source and source[4])
local known=source and number(source[1])and number(source[2])and number(source[3])
and(joint(impact)or extra[impact])
local uid=not animal and actor and actor.model and actor.identity and actor.identity.uid
local binding=uid and bindingFor(h,actor)
local map=binding or(uid and{h=h,model=actor.model,uid=uid})
local points,samples={},{}
local ox,oy,oz
for i=1,if animal then#tags else 19 do
local tag,index
if binding then tag,index=binding[i],binding[i+19]
else
tag,index=resolve(call,h,i)
if map then map[i],map[i+19]=tag,index end
end
if index and not samples[index]then
local a,b,c=call("PED::GET_PED_BONE_COORDS","h,i32,v3->v3",h,tag,0,0,0)
if number(a)and number(b)and number(c)and(a~=0 or b~=0 or c~=0)
and(a-x)^2+(b-y)^2+(c-z)^2<(animal and 64 or 9)then
if i==1 then ox,oy,oz=a,b,c end
samples[index]=true
if ox then
local p=v(a-ox,c-oz,oy-b)
local unique=true
for _,q in pairs(points)do if d2(p,q)<.004^2 then unique=false break end end
if unique then points[i]=p end
end
end
end
if i==1 and not ox then break end
end
if not valid(points,animal)then
if binding then
actor.poseBinding=nil
return F.capture(call,h,animal,source,x,y,z,impact,actor)
end
if not animal or not known then return end
local a,b=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",h)
if not(number(a)and number(b))then return end
local m=math.sqrt(a*a+b*b)
if m<.2 or m>1.05 then return end
local dx,dy=source[1]-x,source[2]-y
local d=v((dx*a+dy*b)/m,source[3]-z,(dx*b-dy*a)/m)
if len(d)>.3 then return packed(27,unit(d))end
return
end
if map then
for i=1,19 do if not points[i]then map=nil break end end
actor.poseBinding=map
end
local function measure(id)
local tag,index=resolve(call,h,1,id)
if not index or samples[index]then return end
local a,b,c=call("PED::GET_PED_BONE_COORDS","h,i32,v3->v3",h,tag,0,0,0)
if number(a)and number(b)and number(c)and(a~=0 or b~=0 or c~=0)
and(a-x)^2+(b-y)^2+(c-z)^2<(animal and 64 or 9)then
local point=v(a-ox,c-oz,oy-b)
for j,q in pairs(points)do
if j<=21 and d2(point,q)<.002^2 then return end
end
return point
end
end
if animal and points[20]then
for k=1,3 do points[23+k]=measure(hash("tail"..k))end
end
local at=points[joint(impact)]
if not at and extra[impact]then
at=measure(impact)
points[23]=at
end
if not at and known and animal then at=between(points,impact)or v(x-ox,z-oz,oy-y)end
if not animal and known and at and source[5]then
local mark=source[5]
if number(mark[1])and number(mark[2])and number(mark[3])and(mark[1]~=0 or mark[2]~=0 or mark[3]~=0)then
local q=v(mark[1]-ox,mark[3]-oz,oy-mark[2])
local j=joint(impact)
local limb=j==6 or j==7 or j==9 or j==10 or j==12 or j==13 or j==16 or j==17
local limit=if j==12 or j==16 then .156 elseif limb then .098 else .205
local nearest=at
if limb then
local axis=diff(points[j+1],at)
local t=0
for k=1,3 do t+=(q[k]-at[k])*axis[k]end
nearest=shift(at,axis,math.clamp(t/len(axis)^2,0,1))
end
if len(diff(q,nearest))<=limit then points[28]=q at=q end
end
end
if at and known then
local direction=diff(v(source[1]-ox,source[3]-oz,oy-source[2]),at)
if len(direction)>.3 then points[22]=unit(direction)end
end
local s={}
for i,p in pairs(points)do
table.insert(s,packed(i,p))
end
return table.concat(s," ")
end

local names={"Pelvis","Lower spine","Upper spine","Neck","Head",
"Left upper arm","Left forearm","Left hand","Right upper arm","Right forearm","Right hand",
"Left thigh","Left calf","Left foot","Left toes","Right thigh","Right calf","Right foot","Right toes","Tail","Tail"}
local captions={
[0x63701876]="Duke 1922",[0x29EB8AE0]="Fairview Kalinga .50",[0xB46F4EFE]="Girardi ES18",[0x362C337E]="Girardi ES9",[0x5875B5DC]="Klose K17",[0x58A6DAA2]="Klose K17 MCD",[0x9FCAD864]="Schlamm DRX",[0xA0F6D6A7]="Scorpio Nipper .38",[0x63900E61]="Duke Mustang .357",[0xB0942FB7]="Hawk & Little .38",[0x796A1F2A]="Hawk & Little Morgan",[0xA96D4140]="Scorpio Akulus",[0x40C2BFB8]="Wortham WCR1",[0x78F78BAD]="AdB PD-90",[0x5EA6E528]="BZI Vatra",[0x3B209582]="Deever Tech DSG",[0x42A2194A]="Schlamm DW-9",[0x9B877501]="Vom Feuer VF5",[0xEDDA1BF8]="Vom Feuer VF5C",[0x241C85A2]="Wortham W-10",[0x817F229B]="Zhang Wu Type 9",[0x73C0E6BD]="Fortune & Son Gorse 425",[0xF238661C]="Fortune & Son Moreland 850",[0x2E40179C]="Girardi AZ1200",[0xA4C51AAE]="Girardi Super400",[0x218CBD7D]="Girardi Verro",[0x8A47693C]="Goodwin Comshot 12",[0x62315124]="Kozlov KVGA-12",[0x6EE185AC]="Mason & Keen Longshot",[0xDD26FA33]="Mason & Keen Shortstraw",[0x3A7F4DE1]="Shrewsbury Drifter",[0xF6A49C8C]="Shrewsbury Hobo",[0xD20C3144]="AdB FRA",[0x298D4E30]="Duke 556",[0x1CDD313E]="Hillinger Heathen",[0x01B42DD9]="Kozlov Hind",[0x5DD5E66D]="Kozlov KZ-59",[0xB371B958]="Vom Feuer VF-G1",[0xE685E32F]="Hawk & Little Mediator",[0xACBF3E81]="Hillinger M306",[0xCF339C0D]="Hillinger M306 TMR",[0x77080F3E]="Wortham W-14",[0x5694B416]="Wortham W-22",[0xF6F083A9]="Fairview FF-50",[0x2F824957]="Fairview FF-SR",[0x13A8DC79]="Fortune & Son Laird 350",[0x3DB03763]="Shrewsbury SM-69",[0xC4E9D4ED]="Shrewsbury SMS-01",[0xD1882243]="AdB M350 Combat MG",[0xF2FB85F4]="Goodwin LMG 6",[0x9C7767FE]="Arras Bullhead",[0x7115D13A]="Deever Tech GLR40",[0x1FEF3CBD]="Hauners H-AT RPG",[0x9A605B86]="Hillinger Boomer",[0xCECD88AB]="Arras Flasher",[0xF591E1D5]="Coil Shocker",[0x82ACE2D4]="Flash Grenade",[0xC24E18BF]="Frag Grenade",[0x517AB3F0]="Molotov",[0x25EAE03C]="Sticky Bomb",[0xA856495A]="Aluminum Bat",[0x29E48687]="Baseball Bat",[0x304358ED]="Baton",[0xE9578D10]="Brass Knuckles",[0x8D6185FC]="Bushcraft Knife",[0x98E79C22]="Chef's Knife",[0xF59F9D17]="Claw Hammer",[0xD5B28DE0]="Cleaver",[0x92B24A47]="Club Hammer",[0x4969611C]="Combat Knife",[0xD39BACD9]="Crowbar",[0xEC26DA4A]="Diving Knife",[0xBB98E9A9]="EDC Knife",[0x1F1A340C]="Fillet Knife",[0x6B992EEE]="Hunting Knife",[0xED6E6008]="Machete",[0x72E7B75C]="Mallet",[0x2EDAFB4B]="Pipe",[0xDC972F17]="Pipe Wrench",[0x25DCBACC]="Pool Cue",[0xFB1F3128]="Shovel",[0x027DF103]="Sledgehammer",[0x44B3E022]="Spade",[0xA17B7528]="Survival Knife",[0x3DEF9F33]="Switchblade",[0xC64CC482]="Torque Wrench",[0x8A545EC9]="Vegetable Knife",[0x6531E559]="Wrench",[0x9B1C613C]="Binoculars",[0xA6023444]="Camera",[0xCCCA787D]="Fishing Rod",[0xEBA4BBDE]="Flashlight",[0xA2FB1CAE]="Gas Can",[0xD17E2826]="Metal Detector",[0x665A20B5]="Basketball",[0x0208AC5F]="Driver",[0xB77A8708]="Easter Egg",[0x300AEA9F]="Football",[0x2B14D923]="Iron",[0x9BFBEA47]="Mini Football",[0x74FBF8D2]="Mini Putter",[0x1D1EABBB]="Putter",[0x7B806ACE]="Tennis Racket",[0xC35C9BF1]="Volleyball",[0x6D3C24F6]="Wedge",[0x48281305]="Wheee Disc"

}
local groups={}
local groupCount=0
function F.caption(id,api)
if type(id)~="number" or id<=0 or id>4294967295 or id%1~=0 then return end
if captions[id]then return captions[id]end
if groups[id]~=nil then return groups[id]or nil end
api=api or(type(vise)=="table" and vise.weapon)
if not api or type(api.find)~="function" then return end
local ok,row=pcall(api.find,id)
if not ok or type(row)~="table" or row.hash~=id then return end
local label
local category=type(row.group)=="string" and row.group:match("^GROUP_([A-Z0-9_]+)$")
if category and#category<=25 then
label=if category=="SMG" or category=="MG" then category
else category:sub(1,1)..category:sub(2):lower():gsub("_"," ")
label..=" class"
end
if groupCount>=128 then table.clear(groups)groupCount=0 end
groups[id]=label or false
groupCount+=1
return label
end
local guns={
[0x63701876]=true,[0x29EB8AE0]=true,[0xB46F4EFE]=true,[0x362C337E]=true,[0x5875B5DC]=true,[0x58A6DAA2]=true,[0x9FCAD864]=true,[0xA0F6D6A7]=true,[0x63900E61]=true,[0xB0942FB7]=true,[0x796A1F2A]=true,[0xA96D4140]=true,[0x40C2BFB8]=true,[0x78F78BAD]=true,[0x5EA6E528]=true,[0x3B209582]=true,[0x42A2194A]=true,[0x9B877501]=true,[0xEDDA1BF8]=true,[0x241C85A2]=true,[0x817F229B]=true,[0x73C0E6BD]=true,[0xF238661C]=true,[0x2E40179C]=true,[0xA4C51AAE]=true,[0x218CBD7D]=true,[0x8A47693C]=true,[0x62315124]=true,[0x6EE185AC]=true,[0xDD26FA33]=true,[0x3A7F4DE1]=true,[0xF6A49C8C]=true,[0xD20C3144]=true,[0x298D4E30]=true,[0x1CDD313E]=true,[0x01B42DD9]=true,[0x5DD5E66D]=true,[0xB371B958]=true,[0xE685E32F]=true,[0xACBF3E81]=true,[0xCF339C0D]=true,[0x77080F3E]=true,[0x5694B416]=true,[0xF6F083A9]=true,[0x2F824957]=true,[0x13A8DC79]=true,[0x3DB03763]=true,[0xC4E9D4ED]=true,[0xD1882243]=true,[0xF2FB85F4]=true
}
function F.projectile(item,counted)
if guns[item]then return true end
local label=F.caption(item)
if not label then return counted==true end
return label=="Pistol class" or label=="Shotgun class" or label=="Rifle class"
or label=="SMG class" or label=="MG class" or label=="Sniper class"
end
function F.append(r,region,tag,pose,time,item,estimated,severity,projectile)
local new=table.concat({region or "",tag or 0,math.floor(time),pose or ""},"/")
if F.caption(item)then new..=(if estimated then "/e" else "/c")..item end
if projectile then new..="/p" end
if type(severity)=="number" and severity>=1 and severity<=4 and severity%1==0 then new..="/s"..severity end
local frames={new}
for item in(r.track or ""):gmatch("[^|]+")do
if#frames>=5 then break end
if item:sub(1,1)~="/" then table.insert(frames,item)end
end
r.track=table.concat(frames,"|")
end
local function partName(animal,region,id,j)
if not animal then return(j and names[j])or(extra[id]and extra[id][2])or region end
local kind=rigs[species(animal)]
local side,limb=region:match("^(%w+) (%w+)$")
if limb=="arm" or limb=="leg" then
local part=if limb=="leg" then "hind leg" else "foreleg"
if kind=="wing" then part=if limb=="arm" then "wing" else "leg"
elseif kind=="ray" or kind=="fish" then part="fin"
elseif kind=="fin" then part=if species(animal)=="Shark" then "fin" else "flipper"
elseif kind=="crab" then part=if limb=="arm" and species(animal)~="Lobster" then "claw" else "leg"
elseif kind=="insect" then part=if limb=="arm" and species(animal)=="Fly" then "wing" else "leg"
elseif kind=="long" or kind=="bell" then return "Body" end
return side.." "..part
end
if region=="Pelvis" and kind~="mammal" and kind~="reptile" then return "Rear body" end
if region=="Torso" then
if kind=="mammal" or kind=="reptile" then
local spine=(j and names[j])or(extra[id]and extra[id][2])
if spine=="Upper spine" or spine=="Lower spine" or spine=="Mid spine" then return spine end
end
return if kind=="shell" or kind=="crab" then "Shell" else "Body"
end
return if j==4 then "Neck" else region
end
function F.details(record,animal)
if not record or not record.track then return record end
local r=table.clone(record)
r.frames={}
for item in r.track:gmatch("[^|]+")do
local region,id,t,s=item:match("^([^/]*)/(%d+)/(%d+)/(.*)$")
if region then
local severity=s:match("/s([1-4])$")
if severity then s=s:sub(1,-4)end
local projectile=s:sub(-2)=="/p"
if projectile then s=s:sub(1,-3)end
local kind,key=s:match("/([ce])(%d+)$")
local caption=key and F.caption(tonumber(key))
if kind then s=s:match("^([^/]*)")end
local bone=tonumber(id)
local j=joint(bone)
local part=if region~="" then partName(animal,region,bone,j)else nil
table.insert(r.frames,{region=if region~="" then region else nil,bone=bone,t=tonumber(t),
joint=j or(if(" "..s):find(" 23,",1,true)then 23 else nil),severity=tonumber(severity),
projectile=projectile or(key~=nil and F.projectile(tonumber(key),false)),
part=part,pose=if s~="" then s else nil,caption=caption,equipped=kind=="e"})
end
end
local now=r.frames[1]
if now then
r.pose=now.pose r.part=now.part r.caption=now.caption r.equipped=now.equipped
r.severity=now.severity r.bone=now.bone r.joint=now.joint r.region=now.region
r.projectile=now.projectile
end
return r
end

local neutral={
{0,0,0},{0,.17,-.028},{0,.38,-.033},{0,.55,-.02},{0,.695,.02},
{.197,.49,0},{.27,.205,-.03},{.352,-.058,.044},{-.197,.49,0},{-.27,.205,-.03},{-.352,-.058,.044},
{.102,-.037,0},{.131,-.464,.03},{.164,-.872,-.018},{.196,-.94,.137},
{-.102,-.037,0},{-.131,-.464,.03},{-.164,-.872,-.018},{-.196,-.94,.137}
}
local function decode(pose,animal)
local p={}
if type(pose)=="string" and#pose<600 then
for i,x,y,z in pose:gmatch("(%d+),(%-?%d+),(%-?%d+),(%-?%d+)")do
local j=tonumber(i)
local a=v(tonumber(x)/1000,tonumber(y)/1000,tonumber(z)/1000)
if j>=1 and j<=28 and len(a)<9 then p[j]=a end
end
end
for _,j in ipairs({22,27})do
if p[j]and math.abs(len(p[j])-1)>.01 then p[j]=nil end
end
if not valid(p,animal)then return if animal then nil else neutral,animal and p[27]end
local axis=if p[6]and p[9]then diff(p[6],p[9])elseif p[12]and p[16]then diff(p[12],p[16])else nil
if animal then axis=diff(p[3]or p[5],p[1])end
if axis then
local a=math.atan2(axis[3],axis[1])
local c,s=math.cos(a),math.sin(a)
for _,r in pairs(p)do r[1],r[3]=c*r[1]+s*r[3],-s*r[1]+c*r[3]end
end
return p
end
local sides={"Left","Right"}
local worldX,worldZ=v(1,0,0),v(0,0,1)
local stance={}
local function viewKind(name,kind)
return if name=="Manatee" then "Manatee" else stance[name]or kind
end
for group,list in pairs({
fowl="Turkey TurkeyHen Chicken Peafowl Dodo",
wader="Crane Heron Egret Flamingo Ibis Spoonbill Stork Gallinule Killdeer Sanderling Sandpiper",
water="Swan Goose Duck Pelican Anhinga Cormorant Loon",
})do
for bird in list:gmatch("%S+")do stance[bird]=group end
end
local function wildlife(p,name,kind,scaled,shell,link,actual,variant)
local pelvis=p[1]
local amphibian=kind=="frog"
local reptile=kind=="reptile"
local iguana=name=="Iguana"
local croc=reptile and name~="Iguana" and name~="Monitor"
local shellback=kind=="shell"
local turtle=name=="Turtle"
local horse,goat=name=="Horse",name=="Goat"
local sheep,boar=name=="Sheep",name=="Pig" or name=="Boar"
local bear,rabbit=name=="Bear",name=="Rabbit"
local ape=name=="Chimpanzee"
local primate=ape or name=="Macaque" or name=="Monkey"
local hoof=name=="Cattle" or name=="Deer" or horse or goat or sheep or boar
local dog=name=="Dog" or name=="Coyote" or name=="Fox"
local cat=name=="Cat" or name=="Bobcat" or name=="Tiger" or name=="Panther"
local rodent=name=="Mouse" or name=="Rat" or name=="Muskrat" or name=="Nutria"
local otter=name=="Otter"
local masked=name=="Raccoon" or name=="Skunk"
local small=name=="Squirrel" or name=="Armadillo" or rodent or rabbit or masked or otter or name=="Opossum"
local wing=kind=="wing"
local standing=stance[name]
local wader=standing=="wader"
local water=standing=="water"
local hen=name=="Chicken"
local height=if wader or name=="Swan" then .739 elseif hen then .631 elseif water then .419 else .555
local bat=name=="Bat"
local fish=kind=="fish"
local whale=name=="Whale"
local manatee=name=="Manatee"
local shark=name=="Shark"
local aqua=fish or kind=="fin" or kind=="ray"
local walking=kind=="mammal" or shellback or amphibian or reptile
local function dot(a,b)return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]end
local function mix(a,b,k)return shift(a,diff(b,a),k)end
local function perpendicular(a,b)return shift(a,b,-dot(a,b))end
local center=unit(diff(p[5],pelvis))
local forward=if not actual or kind=="bell" then worldX else center
local function pair(i,j)
if p[i]and p[j]and len(diff(p[i],p[j]))>.027*scaled then return unit(diff(p[i],p[j]))end
end
local flank=pair(6,9)or pair(12,16)
local vertical=v(0,1,0)
if actual and walking then
local spine=p[3]or p[2]
local base=if p[6]and p[9]then mid(p[6],p[9])else nil
local hip=if p[12]and p[16]then mid(p[12],p[16])else pelvis
local body=spine and unit(diff(spine,pelvis))
local axis=base and unit(diff(base,hip))
if axis and dot(axis,center)>.5 then
forward=if body and dot(body,axis)>.7 then unit(mix(axis,body,.26))else axis
elseif body and dot(body,center)>.74 then forward=body end
if shellback and dot(forward,center)<.95 then forward=unit(mix(forward,center,.68))end
end
local up=perpendicular(vertical,forward)
if len(up)<.05 then up=perpendicular(worldX,forward)end
if flank and math.abs(dot(flank,forward))<.75 then
local normal=unit(cross(forward,flank))
local down=v(0,0,0)
if walking then
for _,i in ipairs({6,9,12,16})do
if p[i]and p[i+2]then down=shift(down,diff(p[i+2],p[i]),1/scaled)end
end
end
if(if math.abs(dot(normal,down))>.11 then dot(normal,down)>0 else dot(normal,up)<0)then normal=shift(normal,normal,-2)end
up=normal
end
up=unit(up)
local left=unit(cross(up,forward))
if flank and dot(left,flank)<0 then left=shift(left,left,-2)end
if standing and actual then
forward=unit(shift(forward,up,-height/math.sqrt(1-height*height)))
up=unit(perpendicular(up,forward))
end
local function at(ref,f,h,w)
return shift(shift(shift(ref,forward,f*scaled),up,h*scaled),left,(w or 0)*scaled)
end
local function pos(f,h,w)return at(pelvis,f,h,w)end
local function measured(i,ref,r)
if not actual or not p[i]then return ref end
local d=len(diff(p[i],ref))/scaled
if d<=r then return p[i]end
return mix(ref,p[i],r*r/(d*d))
end
local function stroke(a,b,g)link(a,b,g,2)end
local function path(g,t,k,loop)
for i=2,#t do link(t[i-1],t[i],g,k)end
if loop then link(t[#t],t[1],g,k)end
end
local function fan(center,outline,g)
local prev
for _,point in ipairs(outline)do
link(center,point,g,1)
if prev then
stroke(prev,point,g)
link(mix(center,prev,.58),mix(center,point,.58),g,0)
end
prev=point
end
end
local function tube(rows,g,n,locked)
local previous,wide=nil,left
for i,r in ipairs(rows)do
local prev,next=(rows[i-1]or r)[1],(rows[i+1]or r)[1]
local axis=if locked then forward else unit(diff(next,prev))
if len(axis)<.5 then axis=forward end
wide=perpendicular(wide,axis)
if len(wide)<.12 then wide=perpendicular(if math.abs(dot(axis,up))<.85 then up else forward,axis)end
wide=unit(wide)
local normal=if locked then up else unit(cross(axis,wide))
local ring={}
for j=1,n do
local a=2*math.pi*(j-1)/n
local point=shift(shift(r[1],wide,scaled*r[2]*math.cos(a)),normal,scaled*(r[3]or r[2])*math.sin(a))
ring[j]=point
if previous then link(previous[j],point,r[4]or g,1)end
end
path(r[4]or g,ring,0,true)
previous=ring
end
end
local function limb(a,b,g,r,t,n)
shell(a,b,g,{{0,r,r},{.42,r*.82+t*.18,r*.78+t*.22},{1,t,t}},n or 5,up)
end
local function oval(a,g,f,h,w,n)
tube({{at(a,-f,0),w*.22,h*.22},{at(a,-f*.58,0),w*.84,h*.84},
{a,w,h},{at(a,f*.58,0),w*.84,h*.84},{at(a,f,0),w*.22,h*.22}},g,n or 6,true)
end
local function eye(a,r,s)
local ring={}
for k=1,8 do
local t=math.pi*k/4
ring[k]=at(a,r*math.cos(t),r*.86*math.sin(t),r*s*.23*math.sin(t))
end
path("Head",ring,2,true)
stroke(at(a,-r*.23,0),at(a,r*.23,0),"Head")
end
local high=if name=="Deer" or horse then .44 elseif primate then .52 elseif rabbit or goat then .33
elseif name=="Tiger" or name=="Panther" then .126
elseif dog or cat or sheep then .24 elseif standing then height elseif wing then .13 elseif hoof then .08
elseif amphibian then .064 elseif shellback then .036 elseif kind=="bell" then 1 else .01
local skull=if actual and kind~="bell" then p[5]else pos(if kind=="bell" then 0 else math.sqrt(1-high*high),high)
local function head(x,y,z)return at(skull,x,y,z)end
if shellback then
local box=variant:find("box",1,true)
local soft=variant:find("softshell",1,true)
local tall=if box then .396 elseif soft then .17 elseif turtle then .269 else .39
local wide=if turtle then .396 else .369
local rim=-.055
local function surface(u,z)
local d=math.max(0,1-u*u-z*z)
return pos(.318+.516*u,rim+tall*d^.62-.026*u*u,wide*z*(1-.09*u))
end
local function panel(poly,growth)
local u,z=0,0
for _,a in ipairs(poly)do u+=a[1]z+=a[2]end
u/=#poly z/=#poly
local outer,inner={},{}
for i,a in ipairs(poly)do
outer[i]=surface(a[1],a[2])
if growth then inner[i]=surface(u+(a[1]-u)*.66,z+(a[2]-z)*.66)end
end
path("Torso",outer,1,true)
if growth then path("Torso",inner,0,true)end
end
local edge,lip,belly={},{},{}
for i=1,24 do
local a=i*math.pi/12
local x,z=math.cos(a),math.sin(a)
local point=surface(x,z)
edge[i]=point
lip[i]=at(point,-.013*x,-.041,-.009*z)
belly[i]=pos(.32+.445*x,-.164+.02*x*x,.278*z)
local g=if x<-.47 then "Pelvis" else "Torso"
link(point,lip[i],g,1)
if i%2==0 then link(lip[i],belly[i],g,0)end
if not soft then
local b=a+math.pi/12
local other=surface(.948*x,.948*z)
link(point,other,g,0)
link(other,surface(.948*math.cos(b),.948*math.sin(b)),g,1)
end
end
path("Torso",edge,2,true)path("Torso",lip,1,true)path("Pelvis",belly,1,true)
for i=1,5 do
local x=(i-3)*.329
local w=.334-.031*math.abs(i-3)
panel({{x-.164,-w*.72},{x,-w},{x+.164,-w*.72},{x+.164,w*.72},{x,w},{x-.164,w*.72}},not soft)
local l=.27*math.sqrt(1-(x/.875)^2)
link(pos(.32+.48*x,-.164,-l),pos(.32+.48*x,-.164,l),"Torso",0)
end
for s=-1,1,2 do
for i=1,4 do
local a,b=(i+1)*math.pi/6,(i-1)*math.pi/6+math.pi/6
local x=(i-3)*.329
local function arc(t)return{-.938*math.cos(t),s*.938*math.sin(t)}end
panel({{x,s*(.334-.031*math.abs(i-3))},{x+.164,s*.218},
{x+.329,s*(.334-.031*math.abs(i-2))},arc(a),arc((a+b)*.5),arc(b)},not soft)
end
end
for s=-1,1,2 do
local t=s*.808
panel({{t,-.19},{t,.19},{s*.812,.46},{s*.94,0},{s*.812,-.46}},not soft)
end
local tail=if turtle then .325 else .222
tube({{pos(-.062,-.082),.052},{pos(-.154,-.112),.038},
{measured(21,pos(-tail,-.154,.025),.108),.007}},"Tail",6)
local neck=measured(4,mix(pos(.644,-.043),skull,.48),.121)
tube({{pos(.609,-.044),.124,.101},{at(neck,-.068,-.009),.114,.087},{neck,.086,.075},
{head(-.084,-.017),.076,.072},{head(-.038,.004),.082,.079},{head(.03,.008),.087,.074},
{head(.085,-.004),.064,.051},{head(.116,-.021),.033,.024},{head(.119,-.038),.012,.008}},"Head",9)
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
eye(head(.048,.026,.073*s),.018,s)
path("Head",{head(.012,-.032,.076*s),head(.084,-.03,.058*s),head(.119,-.038)},2)
stroke(head(.095,.009,.035*s),head(.102,.006,.032*s),"Head")
for k=1,2 do
local hind=k==2
local g=side..(if hind then " leg" else " arm")
local j=if hind then 12+(i-1)*4 else 6+(i-1)*3
local step=(if hind then 1 else -1)*s*.045
local root=measured(j,pos(if hind then .055 else .587,-.073,.217*s),.114)
local knee=measured(j+1,pos(if hind then -.018 else .607,-.105,.36*s),.124)
local pad=measured(j+2,pos((if hind then -.055 else .767)+step,-.235,.392*s),.179)
local foot=at(pad,if hind then .022 else .054,-.05,s*.016)
local w=if turtle then .059 else .087
local endWidth=if hind then w*.99 else w*1.19
tube({{root,w,.081},{mid(root,knee),w*1.08,.085},{knee,w,.073},
{mid(knee,pad),endWidth*.91,if hind then w*.86 else .057},{pad,endWidth,.053},
{foot,endWidth*.84,.044}},g,7)
oval(foot,g,if hind then .083 else .079,.042,endWidth,6)
for n=-2,2 do
local t=n*endWidth*.35
local base=at(foot,.048,.018,s*t)
local tip=at(base,.061-.009*math.abs(n),-.05,s*t*.32)
stroke(base,tip,g)
link(tip,at(base,-.012,0,.011*s),g,1)
end
end
end
return
end
local function tail(rows)
local skin={}
for i,r in ipairs(rows)do
local next=rows[i+1]
table.insert(skin,r)
if next then
local center=mid(r[1],next[1])
local neighbors=mid((rows[i-1]or r)[1],(rows[i+2]or next)[1])
table.insert(skin,{shift(center,diff(center,neighbors),.125),(r[2]+next[2])*.5,((r[3]or r[2])+(next[3]or next[2]))*.5})
end
end
tube(skin,"Tail",6)
end
if not kind then
local function chain(g,...)
local last
for _,j in ipairs({...})do
if p[j]then
if last then limb(last,p[j],g,.034,.025)end
last=p[j]
end
end
end
chain("Torso",1,2,3,4,5)
chain("Tail",1,20,24,25,26,21)
for i,side in ipairs(sides)do
local j,k=6+(i-1)*3,12+(i-1)*4
chain(side.." arm",j,j+1,j+2)
chain(side.." leg",k,k+1,k+2,k+3)
end
return
end
if walking then
local cow=name=="Cattle"
local tiger=name=="Tiger"
local bigcat=tiger or name=="Panther"
local deer=name=="Deer"
local squirrel=name=="Squirrel"
local armored=name=="Armadillo"
local stout=dog and(variant:find("rottweiler",1,true)or variant:find("bull",1,true)or variant:find("boxer",1,true))
local toad=name=="Toad"
local depth=if cow then .279 elseif deer then .189 elseif toad then .289 elseif amphibian then .227 elseif croc then .151 elseif reptile then .121
elseif stout then .215 elseif small then .186 else .192
local width=if cow then .203 elseif deer then .124 elseif toad then .421 elseif amphibian then .351 elseif croc then .214 elseif reptile then .176
elseif small then .184 elseif stout then .169 else .143
local hip=if amphibian then .093 else 0
if bear then depth,width=.301,.244
elseif bigcat then depth,width=if tiger then .231 else .202,if tiger then .176 else .151
elseif boar or sheep then depth,width=.253,.207
elseif horse then depth,width=.236,.167
elseif primate then depth,width=.179,.166
elseif rabbit then depth,width=.235,.201
elseif otter then depth,width=.134,.126 end
local x=if deer or horse or primate then .594 elseif amphibian then .721 elseif small then .702 elseif reptile then .735 else .677
local shoulder=pos(x,0)
local curve=measured(2,pos(.238,.024),.129)
local midline=measured(3,pos(x*.75,.034),.157)
local rise=math.clamp(dot(diff(midline,pelvis),up)/scaled,-.085,.083)
local function trunk(a,b,w,h,g)
local k=math.clamp(a/x,0,1)
local arch=(if rabbit then .158 elseif bear then .075 elseif small and not otter then .078 else 0)*math.sin(k*math.pi)
if primate then arch+=.329*k end
local bend=if k<.5 then mix(pelvis,curve,k*2)else mix(curve,midline,(k-.5)*2)
local z=dot(diff(bend,pelvis),left)/scaled
return{pos(a,arch+b*depth+rise*k,z),width*w,depth*h,g}
end
if amphibian or reptile then
local frog=amphibian
tube({trunk(-.095,0,.46,.54,"Pelvis"),trunk(.026,0,.76,.78,"Pelvis"),trunk(.192,.02,1,.98),
trunk(.365,0,1.09,1.08),trunk(.554,0,1.03,1),trunk(.72,0,.88,.89),trunk(.815,.02,.73,.76)},"Torso",10,true)
if reptile then
for s=-1,if iguana then -1 else 1,2 do
local ridge={}
for k=if iguana then -4 else 0,if iguana then 14 else 12 do
local a=k/12
local row=trunk(.763*a,0,1,.77+.26*math.sin(math.pi*a))
local o=at(row[1],0,row[3],if iguana then 0 else s*.056)
table.insert(ridge,o)
local tip=at(o,if iguana then -.044 else -.021,if iguana then .069+.081*a else .022)
path("Torso",{o,tip,at(o,.028,-.006)},1)
end
path("Torso",ridge,1)
end
end
local size=if toad then .379 elseif frog then .331 elseif croc then .153 elseif iguana then .135 else .112
local length=if frog then .206 elseif name=="Caiman" then .31 elseif croc then .419 else .137
local y=if toad then .237 elseif frog then .194 elseif iguana then .137 else .097
local tip=if frog then .38 elseif name=="Alligator" then .659 elseif name=="Caiman" or iguana then .495 else .353
if iguana then
fan(head(.081,-.057),{head(.023,-.218),head(-.098,-.31),head(-.179,-.273),
head(-.269,-.124),head(-.221,-.068)},"Head")
end
tube({{pos(.685,0),width*.89,depth*.88},{head(-.158,0),size*.9,y*.91},
{head(-.05,0),size,y},{skull,size,y},{head(length*.32,-.012),size*.87,y*.78},
{head(length*.75,-.026),size*tip*1.23,y*.575},{head(length,-.019),size*tip,y*.48},
{head(length+.024,-.021),size*tip*.68,y*.21}},"Head",10)
for s=-1,1,2 do
local o=head(.008,y*.78,s*size*.7)
local r=if toad then .052 elseif frog then .072 elseif croc then .035 else .024
oval(o,"Head",r*1.26,r,r)
eye(at(o,r*.52,r*.15,s*r*.79),r*.562,s)
path("Head",{head(-.039,-.036,s*size*.98),head(length*.35,-.04,s*size*.83),
head(length*.86,-.041,s*size*tip*1.15),head(length+.022,-.034,s*size*tip*.62)},2)
if iguana then
oval(head(-.066,-.018,s*.123),"Head",.054,.062,.021)
elseif croc then
local nostril=head(length-.018,.023,s*size*tip*.58)
path("Head",{head(-.149,.065,.079*s),at(o,-.019,.034),at(o,.038,.029),
head(.137,.049,.051*s),head(length*.72,.024,.04*s),nostril,at(nostril,.006,.016),at(nostril,.036,-.014)},2)
stroke(head(length+.022,-.034),head(length+.022,-.034,s*size*tip*.62),"Head")
end
end
else
local tuck=if bear or boar or rabbit or sheep then .997 elseif cow or armored then .88 else .72
if primate then shoulder=pos(x,.316)end
tube({trunk(-.158,-.22,.45,.49,"Pelvis"),trunk(-.113,-.225,.85,.832,"Pelvis"),
trunk(.013,-.141,1,.97,"Pelvis"),trunk(.14,-.091,.9,.876),trunk(.235,-.025,.85,tuck),
trunk(.367,-.167,.959,.912),trunk(.492,-.242,1.05,1.049),trunk(x-.052,-.217,1.017,1.12),
trunk(x+.057,-.186,.85,.97),trunk(x+.112,-.12,.62,.64)},"Torso",10,true)
local n=measured(4,mix(shoulder,skull,.459),.154)
local neckWidth=if stout or cow then .154 elseif deer then .085 elseif small then .101 else .126
local hw=if stout then .14 elseif deer then .083 elseif armored then .089 elseif squirrel then .122 else .118
local snout=if armored then .239 elseif stout then .171 elseif dog then .205 elseif hoof then .235 else .137
local dip=if hoof then -.121 elseif armored then -.098 elseif squirrel then -.036 else -.06
local endw=if armored then .013 elseif stout then .081 elseif deer then .042 else .054
if horse then
hw,snout,dip,neckWidth=.099,.205,-.242,.132
for i=0,8 do
local a=mix(at(shoulder,-.096,.17),head(-.066,.084),i/8)
path("Head",{a,at(a,-.054,.024),at(a,-.057,-.092,.068)},2)
end
elseif rabbit then hw,snout,dip=.16,.143,-.082
elseif boar then
hw,snout,dip,endw,neckWidth=.162,.198,-.082,.066,.194
oval(head(.202,-.072),"Head",.027,.061,.069)
elseif bear then hw,snout,dip,endw,neckWidth=.159,.184,-.061,.081,.203
elseif cow then hw,snout,dip,endw,neckWidth=.132,.233,-.157,.087,.172
elseif bigcat then
hw,snout,dip,endw,neckWidth=if tiger then .154 else .132,.133,-.068,.078,if tiger then .168 else .137
elseif primate then hw,snout,dip,endw=.159,.136,-.063,.082
elseif rodent then hw,snout,endw=.121,.185,.021
elseif goat or sheep then hw,snout,dip=.112,.141,-.123 end
tube({{pos(x-.135,.012),width*.86,depth*.91},{at(shoulder,-.012,.044),neckWidth*1.17,neckWidth*1.2},
{n,neckWidth,neckWidth*1.136},{mix(n,skull,.621),hw*.94,hw},{head(-.05,.013),hw,hw},
{head(.014,.012),hw*1.01,hw*1.064},{head(snout*.364,dip*.207),hw*.834,hw*.814},
{head(snout*.572,dip*.54),endw*1.164,hw*.514},{head(snout*.919,dip),endw,hw*.437},
{head(snout,dip+.004),endw*.832,hw*.287}},"Head",9)
if not armored then oval(head(snout*.966,dip+.027),"Head",.026,.027,endw*.795)end
for s=-1,1,2 do
eye(head(hw*.428,hw*.326,s*hw*.883),if squirrel then .022 else .016,s)
if cat then
for n=-1,1 do link(head(.103,-.029,.052*s),head(.151,n*.044,.181*s),"Head",1)end
end
path("Head",{head(.021,-hw*.53,s*hw*.803),head(.099,dip-.013,s*endw*1.11),
head(snout,dip-.009,s*endw*.804)},2)
local ear=head(-.048,hw*.766,s*hw*.692)
if rabbit then
local midEar=at(ear,-.117,.178,.032*s)
tube({{ear,.029,.039},{midEar,.046,.071},{at(ear,-.218,.337,.068*s),.034,.045},
{at(ear,-.231,.367,.067*s),.01,.008}},"Head",7)
stroke(ear,at(midEar,-.076,.131,s*.044),"Head")
continue
elseif bigcat then
local o=at(ear,-.012,.009,s*.011)
local rim={}
for i=0,8 do
local t=i*math.pi/8
table.insert(rim,at(o,.055*math.cos(t),.071*math.sin(t),s*.024*math.sin(t)))
end
fan(at(o,-.014,-.023,s*.034),rim,"Head")
if tiger then
fan(head(-.027,-.121,s*.168),{head(-.09,.051,s*.11),head(.028,.003,s*.144),head(.066,-.079,s*.088)},"Head")
end
continue
elseif squirrel then
oval(at(ear,-.012,.012,.009*s),"Head",.041,.067,.032)
continue
elseif bear or primate or rodent then
oval(at(ear,-.027,if primate then -.097 else .008,.032*s),"Head",.072,.073,.036)
continue
elseif goat then
local base=head(-.034,.073,.063*s)
local curve=at(base,-.056,.132,.025*s)
limb(base,curve,"Head",.036,.023)
limb(curve,at(base,-.163,.205,.036*s),"Head",.023,.006)
fan(head(.034,-.269,.02*s),{head(.001,-.093),head(.064,-.141),head(.114,-.138)},"Head")
elseif name=="Boar" then
limb(head(.125,-.132,.064*s),head(.161,-.034,.094*s),"Head",.023,.003)
end
local flap=stout or variant:find("retriever",1,true)or variant:find("hound",1,true)
local tip=if flap then at(ear,.005,-.102,s*.078)
elseif hoof then at(ear,-.099,.076,s*.134)else at(ear,-.058,if armored then .06 else .124,s*.058)
fan(tip,{at(ear,-.063,-.037),at(ear,-.035,.02,s*.029),at(ear,.027,.011,s*.029),at(ear,.05,-.037),at(ear,-.063,-.037)},"Head")
end
if armored then
for k=1,9 do
local a=.142+.036*k
local top={}
for j=0,8 do
local b=math.pi*j/8
table.insert(top,pos(a,.067+depth*.986*math.sin(b),width*math.cos(b)))
end
path("Torso",top,1)
end
end
end
if croc then
local rows={{pelvis,.165,.132}}
local last=0
local joints={20,24,25,26,21}
for i,t in ipairs({.096,.29,.536,.812,1})do
local j=joints[i]
local pt=measured(j,pos(-1.56*t,-.135*t,.296*math.sin(4.04*t)*t),.34)
local a=rows[i]
local w,h=.163*(1-t)^1.4+.004,.123*(1-t)^.6+.009
rows[i+1]={pt,w,h}
local n=math.ceil(19*(t-last))
last=t
for k=1,n do
local u=(k-.5)/n
local y=a[3]+(h-a[3])*u
for s=-1,if i<4 then 1 else -1,2 do
local b=if i<4 then s*.41*(a[2]+(w-a[2])*u)else 0
local crest=at(mix(a[1],pt,u),-.016,y*1.166,b)
path("Tail",{at(mix(a[1],pt,(k-1)/n),0,y*.81,b),crest,at(mix(a[1],pt,k/n),0,y*.83,b)},2)
end
end
end
tail(rows)
elseif bear or ape or rabbit or name=="Bobcat" then
if bear then oval(pos(-.147,.016),"Tail",.043,.043,.052)
elseif not ape then oval(pos(-.167,.023),"Tail",.081,.075,.069)end
elseif not amphibian then
local base=measured(20,pos(-.106,.04),.149)
local a,b,c,d,r,h
if rodent or name=="Opossum" or otter then
a,b,c,d=pos(-.316,-.124),pos(-.591,-.258,.088),pos(-.869,-.29,.175),pos(-1.191,-.266,.088)
r,h=if otter then .118 else .034,if otter then .075 else .021
elseif bigcat then
a,b,c,d=pos(-.317,-.066),pos(-.484,-.374,.04),pos(-.692,-.564,.097),pos(-.923,-.456,.162)
r,h=.062,if tiger then .049 else .038
elseif masked or name=="Fox" or name=="Coyote" or primate then
local lift=if name=="Skunk" then .65 elseif primate then -.63 else -.35
a,b,c,d=pos(-.29,lift*.23),pos(-.51,lift*.62),pos(-.692,lift),pos(-.91,lift*.94)
r,h=.055,if cat or primate then .033 else .109
elseif horse then
a,b,c,d=pos(-.176,.055),pos(-.232,-.232),pos(-.275,-.546),pos(-.4,-.794)
r,h=.047,.067
elseif goat or sheep or boar then
a,b,c,d=pos(-.14,.073),pos(-.216,.071),pos(-.262,.126),pos(-.259,.192)
r,h=.037,.027
elseif squirrel then
a,b,c,d=pos(-.301,.179),pos(-.314,.512),pos(-.031,.691),pos(.418,.515)
r,h=.071,.144
elseif reptile then
a,b,c,d=pos(-.42,-.019,.042),pos(-.86,-.053,.193),pos(-1.32,-.088,.21),pos(-1.67,-.095,-.123)
r,h=.119,.061
elseif cat then
a,b,c,d=pos(-.254,.124),pos(-.297,.419),pos(-.238,.636),pos(-.333,.777)
r,h=.037,.031
elseif cow then
a,b,c,d=pos(-.172,-.078),pos(-.194,-.334),pos(-.216,-.53),pos(-.246,-.716)
r,h=.024,.016
elseif deer then
a,b,c,d=pos(-.155,.035),pos(-.214,-.008),pos(-.263,-.05),pos(-.269,-.108)
r,h=.046,.056
elseif armored then
a,b,c,d=pos(-.247,-.128),pos(-.414,-.209),pos(-.614,-.244),pos(-.861,-.247,.116)
r,h=.084,.052
else
a,b,c,d=pos(-.234,.079),pos(-.37,.175),pos(-.406,.332),pos(-.325,.464)
r,h=.042,.036
end
local tip=measured(21,d,if dog then 1.3 else .52)
local function follow(i,ref,t)
local point=ref
if actual and p[21]and not p[i]then
point=mix(base,tip,t)
if dog then point=at(point,-.077*math.sin(t*math.pi),.021*math.sin(t*math.pi))end
end
return measured(i,point,.51)
end
if squirrel or cat or name=="Dog" then
local keys={pelvis,base,follow(24,a,.25),follow(25,b,.51),follow(26,c,.76),tip}
local sizes=if squirrel then{r,r,.092,h,.157,.014}else{r,r,h,h*.89,h*.82,h*.66}
local rows={{pelvis,r}}
for k=1,5 do
local l,r=keys[k],keys[k+1]
local u=shift(l,diff(r,keys[k-1]or l),1/6)
local v=shift(r,diff(l,keys[k+2]or r),1/6)
for i=1,3 do
local t=i/3
local x,y,z=mix(l,u,t),mix(u,v,t),mix(v,r,t)
local w=if squirrel and k==5 then t*t else t
table.insert(rows,{mix(mix(x,y,t),mix(y,z,t),t),sizes[k]*(1-w)+sizes[k+1]*w})
end
end
if cat then
local axis=unit(diff(tip,rows[#rows-1][1]))
table.insert(rows,{shift(tip,axis,h*.48*scaled),h*.18})
end
tube(rows,"Tail",6)
else
tail({{pelvis,r},{base,r},{follow(24,a,.25),.5*(r+h)},{follow(25,b,.51),h},
{follow(26,c,.76),if cow then .028 else h*.61},{tip,.008}})
end
end
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
for k=1,2 do
local hind=k==2
local g=side..(if hind then " leg" else " arm")
local j=if hind then 12+(i-1)*4 else 6+(i-1)*3
local root=measured(j,pos(if hind then hip else x,-.054,s*width*.732),.275)
local reach=if deer then .942 elseif cow then .769 elseif small then .37 else .678
local w=if cow then .071 elseif deer then .044 elseif small then .043 else .056
if horse then reach,w=.911,.059
elseif goat or sheep then reach,w=.623,.046
elseif boar then reach,w=.492,.065
elseif bear then reach,w=.64,.107
elseif bigcat then reach,w=.617,if tiger then .081 else .068
elseif primate then
reach,w=.56,.068
if not hind then root=measured(j,pos(x,.259,s*.149),.27)end
elseif rabbit then reach,w=.368,if hind then .082 else .041
elseif otter then reach,w=.238,.044 end
local knee,ankle,pad
local step=s*(if hind then -.047 elseif small then -.028 else -.052)
if amphibian then
if hind then
knee,ankle,pad=pos(.45,-.108,s*.41),pos(-.09,-.22,s*.474),pos(.082,-.317,s*.51)
else
knee,ankle,pad=pos(.553,-.178,s*.424),pos(.769,-.299,s*.488),pos(.875,-.319,s*.509)
end
w=if hind then .104 else .054
elseif reptile then
local z=if hind then .051 else .699
local d=if hind then 1 else -1
knee=pos(z+.094*d,-.034,s*.254)
ankle=pos(z-.111*d+step,-.183,s*.31)
pad=at(ankle,-.049*d,-.018,s*.037)
w=if croc then(if hind then .074 else .052)elseif hind then .056 else .041
else
local z=if hind then hip else x
local spread=s*(width*.812+.018)
knee=pos(z+(if hind then .143 else -.103),-.473*reach,spread)
ankle=pos(z+(if hind then -.086 else -.015)+step,-(if hind then .721 else .894)*reach,spread)
pad=pos(z+(if hind then -.087 else .016)+step,-reach,spread)
end
if bear or cow or bigcat then
local span=s*width*.874
if hind then
knee=pos(if bigcat then .153 else .074,-.485*reach,span)
ankle=pos((if bear then -.039 else -.077)+step,-(if bear then .842 else .674)*reach,span)
pad=pos((if bear then .026 elseif cow then -.043 else .004)+step,-reach,span)
else
knee=pos(x-.065,-.51*reach,span)
ankle=pos(x+step,-.862*reach,span)
pad=pos(x+.015+step,-reach,span)
end
elseif rabbit and hind then
knee,ankle,pad=pos(.282,-.193,s*.156),pos(-.058,-.311,s*.165),pos(.132,-.364,s*.165)
elseif primate and not hind then
knee,ankle,pad=pos(.542,-.131,s*.202),pos(.803+step,-.426,s*.194),pos(.801+step,-.558,s*.194)
end
knee=measured(j+1,knee,.37)
ankle=measured(j+2,ankle,.42)
pad=if hind then measured(j+3,pad,.43)elseif actual and p[j+2]then at(ankle,.024,-.058)else pad
local thigh=if hind then w*1.92 else w*1.49
if amphibian then thigh=w*1.14 elseif bear then thigh=w*1.54 end
tube({{root,thigh},{mix(root,knee,.354),thigh*1.026,thigh*1.186},{mix(root,knee,.782),thigh*.708},
{knee,w},{mix(knee,ankle,.376),w*.972},{mix(knee,ankle,.829),w*.572},
{ankle,w*.618},{pad,w*.554}},g,6)
if croc then
local toes={}
for n=-2,if hind then 1 else 2 do
local f=n+(if hind then .5 else 0)
local toe=at(pad,.147-.035*math.abs(f),-.034,s*(.049*f+.04))
table.insert(toes,toe)
stroke(pad,toe,g)
end
if hind then path(g,toes,1)end
elseif amphibian or reptile then
local foot=at(pad,.059,-.022,s*.025)
limb(pad,foot,g,.039,.041,4)
for n=-2,2 do
local toe=at(foot,(if amphibian then .138 else .084)-.023*math.abs(n),.009,n*.044*s)
local joint=at(mid(foot,toe),0,.016)
path(g,{foot,joint,toe},1)
link(at(foot,.016,0,s*.009*n),toe,g,0)
end
elseif bear or bigcat then
local foot=at(pad,.035,-.01)
oval(foot,g,.092,.049,if bear then .086 else .072,6)
for n=-2,2 do
local toe=at(foot,.101-.007*n*n,-.02,n*.031)
path(g,{at(foot,.035,.032,n*.028),toe,at(foot,.028,-.041,n*.029)},1)
if bear then stroke(toe,at(toe,.022,-.018),g)end
end
elseif hoof then
tube({{at(pad,-.017,-.029),.025,.036},{at(pad,.012,-.033),.041,.048},
{at(pad,.063,-.046),.039,.031},{at(pad,.086,-.059),.026,.018}},g,6,true)
stroke(at(pad,.048,-.024),at(pad,.086,-.068),g)
else
local foot=at(pad,.041,-.004)
oval(foot,g,.071,.039,.053,5)
for n=-1,1 do
local claw=at(foot,.083-.012*math.abs(n),-.019,n*.023)
path(g,{at(foot,.031,.032,n*.024),claw,at(foot,.029,-.036,n*.025)},1)
end
end
end
end
return
end
if kind=="bell" then
local last
for _,profile in ipairs({{.022,.111},{.162,.092},{.307,.046},{.411,-.045},{.458,-.176},{.435,-.244},{.369,-.206}})do
local row={}
for k=1,24 do
local t=k*math.pi/12
local a=profile[1]
row[k]=head(a*math.cos(t),profile[2]+.017*math.sin(8*t)*a/.46,a*math.sin(t))
if last then link(last[k],row[k],"Head",k%2)end
end
path("Head",row,1,true)
last=row
end
for j=1,16 do
local t=j*math.pi/8
local r=if j%4==0 then .113 else .389
local prev=head(r*math.cos(t),-.195,r*math.sin(t))
local strand={{prev,.045}}
for k=1,14 do
local d=k/14
local off=.066*d*math.sin(8*d+t)
local next=head(r*(1-d*.32)*math.cos(t)+off,-.195-d*(if j%4==0 then .874 else .576+.093*math.sin(j)),
r*(1-d*.26)*math.sin(t)+.071*d*math.cos(6*d-t))
if j%4==0 then
if k%2==0 then table.insert(strand,{next,.036*(1.08-d)})end
else link(prev,next,"Torso",1)end
prev=next
end
if j%4==0 then tube(strand,"Torso",5)end
end
return
end
if kind=="long" then
local snake=name=="Snake"
local r=if snake then .041 else .074
local bend=if snake then .34 else .19
tail({{pelvis,r},{measured(20,pos(-.236,-.012,bend*.763),.299),r*.884},
{measured(24,pos(-.561,-.016,bend),.566),r*.704},{measured(25,pos(-.882,-.018,bend*.377),.67),r*.572},
{measured(26,pos(-1.165,-.016,-bend*.246),.753),r*.362},{measured(21,pos(-1.491,-.018,-bend*.351),.94),.006}})
local rows={{pelvis,r}}
local back=measured(2,pos(.301,-.013,-bend),.379)
local chest=measured(3,pos(.624,-.01,-bend*.717),.38)
local neck=measured(4,head(-.131,-.022,-.068),.173)
for i=1,17 do
local t=i/17
local a,b,c=mix(pelvis,back,t),mix(back,chest,t),mix(chest,neck,t)
local o=mix(mix(a,b,t),mix(b,c,t),t)
table.insert(rows,{o,r*(1-.271*t),r*.856})
end
tube(rows,"Torso",8)
tube({{neck,r*.718},{head(-.071,-.005),r*.986,r*.825},{head(-.018,.004),r*1.261,r},
{skull,r*1.101,r*.919},{head(.056,-.006),r*.879,r*.648},{head(.095,-.007),r*.493,r*.362}},"Head",8)
for s=-1,1,2 do
eye(head(.028,r*.47,s*r*.844),r*.221,s)
path("Head",{head(-.021,-r*.388,s*r*1.063),head(.065,-r*.433,s*r*.779),head(.092,-r*.31,s*r*.381)},1)
end
if snake then
local tip=head(.193,-.018)
stroke(head(.093,-.017),tip,"Head")
for s=-1,1,2 do stroke(tip,at(tip,.043,0,s*.014),"Head")end
end
return
end
if standing then
local turkey=name=="Turkey"
local pea=name=="Peafowl"
local dodo=name=="Dodo"
local pink=name=="Flamingo"
local pouch=name=="Pelican"
local spoon=name=="Spoonbill"
local smallBird=name=="Killdeer" or name=="Sanderling" or name=="Sandpiper"
local diver=name=="Anhinga" or name=="Cormorant"
local coot=name=="Gallinule"
local broad=turkey or dodo
local size=if broad then .355 elseif hen or coot then .30 elseif smallBird then .232 elseif wader then .155
elseif diver then .17 elseif name=="Duck" or name=="Loon" then .254 elseif water then .215 else .267
local r=if dodo then .154 elseif coot or smallBird then .118 elseif hen or water then .104 elseif wader then .064 else .089
local base=pos(.542,.061)
tube({{pos(-.268,.114),.065,.052,"Pelvis"},{pos(-.128,.071),size*.66,size*.59,"Pelvis"},
{pelvis,size*.91,size*.874,"Pelvis"},{measured(2,pos(.21,-.015),.111),size,size},
{measured(3,pos(.403,.004),.117),size*.97,size*.99},
{pos(.547,.016),size*.793,size*.881},{pos(.655,.084),size*.41,size*.456}},"Torso",10,true)
local neck=measured(4,head(-.136,-.109),.103)
local t=if hen or dodo then .154 elseif smallBird or coot then .104 elseif wader then .037
elseif diver or name=="Swan" then .054 elseif water or turkey then .082 else .068
local bend=at(mid(neck,base),if smallBird or coot then .029 elseif wader then -.125 elseif name=="Swan" then -.069 else .018,.014)
tube({{base,size*.549},{pos(.608,.146),t*1.19},{bend,t},
{at(mix(bend,neck,.53),if wader then -.032 else 0,0),t*.89},
{neck,t*.803},{head(-r*.6,-r*.48),r*.792},{skull,r*.908}},"Torso",8)
oval(skull,"Head",r*1.18,r,r,8)
local bill=if pouch then .54 elseif pink or name=="Killdeer" or coot or turkey then .176
elseif name=="Ibis" or name=="Stork" then .388 elseif spoon then .434
elseif wader or diver then .314 elseif water or dodo then .276 else .202
local dip=if pink then -.164 elseif name=="Ibis" then -.181 elseif pouch or dodo then -.108 else -.041
local endw=if spoon then .087 elseif pink or name=="Duck" then .042 else .004
tube({{head(r*.79,-.011),r*.61,r*.49},{head(bill*.61,dip*.208),.032,if pouch then .091 elseif pink or dodo then .063 else .029},
{head(bill*.855,dip*.59),endw*1.16,if spoon then .037 elseif dodo then .051 else .026},
{head(bill,dip),endw*.63,.009}},"Head",7,true)
if hen then
path("Head",{head(-.09,.066),head(-.099,.146),head(-.052,.128),head(-.036,.186),
head(.006,.143),head(.051,.179),head(.096,.068)},2,true)
oval(head(.072,-.126),"Head",.026,.059,.029,4)
elseif turkey or name=="TurkeyHen" then
tube({{head(.028,-.058),.021},{head(.013,-.123),.038},{head(-.025,-.172),.027},
{head(-.04,-.207),.043},{head(-.074,-.254),.016}},"Head",6)
if turkey then
tube({{head(.064,.054),.019},{head(.117,.03),.024},{head(.132,-.016,.03),.015},
{head(.121,-.076,.041),.007}},"Head",5)
for i=-1,1 do
path("Torso",{pos(.591,-.066,i*.016),pos(.641,-.18,i*.021),pos(.621+i*.018,-.344,i*.012)},2)
end
end
elseif pea then
for k=-2,2 do
local endpt=head(-.099+k*.037,.225-.007*k*k)
stroke(head(-.028,.071),endpt,"Head")
stroke(endpt,at(endpt,-.022,.015),"Head")
end
end
local endpt=measured(21,if hen then pos(-.541,.431)elseif turkey or pea then pos(-.464,1.116)
elseif dodo then pos(-.373,.226)elseif standing=="fowl" or diver then pos(-.787,-.037)else pos(-.394,.133),.192)
if turkey or pea then
local baseTail=pos(-.132,.079)
local function vane(k,t)
local a=k*.146
local endrow=at(mix(baseTail,endpt,math.cos(a)),.145*math.sin(a),0,math.sin(a))
return at(mix(baseTail,endrow,t),-.142*math.sin(math.pi*t),-.081*(1-math.cos(a))*t)
end
for n=-9,9 do
local edge=vane(n,1)
local low,high=vane(n-.5,.977),vane(n+.5,.977)
local shaft={baseTail}
for _,k in ipairs({.388,.616,.814,.91})do table.insert(shaft,vane(n,k))end
table.insert(shaft,edge)
path("Tail",shaft,if n%2==0 then 2 else 1)
path("Tail",{low,edge,high},2)
path("Tail",{vane(n-.5,.814),low},1)
for _,t in ipairs({.388,.616,.814,.91})do
link(vane(n-.5,t),vane(n+.5,t),"Tail",if t==.91 then 2 else 1)
end
if pea then
path("Tail",{vane(n-.256,.754),vane(n,.794),vane(n+.256,.754),vane(n,.674)},2,true)
end
end
end
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local arm,leg=side.." arm",side.." leg"
eye(head(.041,.023,s*r*.885),r*.182,s)
path("Head",{head(.08,-.031,s*r*.45),head(bill*.65,dip*.238,s*.033),head(bill,dip)},2)
if turkey then
path("Head",{head(-.084,.055),head(0,.095),head(.073,.061),head(.122,.027),head(bill,dip)},2)
path("Head",{head(.059,-.066),head(.031,-.128),head(.004,-.216),head(-.071,-.263)},2)
path("Torso",{head(-.08,-.21),pos(.68,.108,s*.055),pos(.642,-.049,s*.136),pos(.51,-.213,s*.172)},2)
end
if not turkey and not pea then
local feathers={}
for k=0,7 do
table.insert(feathers,at(endpt,.0012*k*k,(if hen then -.004 else .001)*k*k,s*.022*k))
end
fan(pos(.038,.036,s*.045),feathers,"Tail")
end
local j,k=6+(i-1)*3,12+(i-1)*4
local root=measured(j,pos(.502,size*.479,s*.634*size),.119)
local elbow=measured(j+1,pos(.243,size*.56,s*size*.874),.105)
local wrist=measured(j+2,pos(.358,-.051,s*size),.104)
local tips={}
for f=0,10 do
local u=f/10
local edge=pos(.353-(if turkey then .693 else .59)*u,-size*(.728*math.sin(3.46*u)+(if turkey then u*.9 else 0)),s*size*(1.102-u*u*.709))
table.insert(tips,edge)
if f>0 then
local notch=mix(wrist,mid(tips[f],edge),.965)
path(arm,{tips[f],notch,edge},2)
link(wrist,edge,arm,1)
end
end
path(arm,{tips[1],wrist,root,elbow,tips[11]},2)
local line={}
for n=1,11 do
local cover=mix(wrist,tips[n],.56)
table.insert(line,cover)
if n%2==1 then link(mix(root,elbow,n/11),cover,arm,1)end
end
path(arm,line,1)
local h=if coot or smallBird then .493 elseif wader then 1 elseif water then .418
elseif turkey or dodo then .626 else .671
local z=s*size*.5
local hip=measured(k,pos(.184,-.044,z),.125)
local tucked=pink and i==1
local ankle=measured(k+1,pos(if tucked then .016 else .086-s*.068,-h*(if tucked then .366 else .625),z),.185)
local foot=measured(k+2,pos(if tucked then .486 else .207-s*.135,if tucked then -.16 else -h,z),.194)
local scale=if broad then .032 elseif wader and not coot then .017 else .023
tube({{hip,size*.36},{pos(.276,-h*.303,z),size*.246},{mix(hip,ankle,.84),scale},
{ankle,scale*1.17},{mix(ankle,foot,.242),scale*.752},{foot,scale*.833}},leg,6)
local toes={}
for f=-1,1 do
local toe=at(foot,(if smallBird then .127 elseif coot then .263 else .209)-.094*math.abs(f),-.026,f*.131)
table.insert(toes,toe)
if not water then
local knuckle=at(mid(foot,toe),0,.009)
path(leg,{foot,knuckle,toe,at(toe,.024,-.011)},2)
path(leg,{foot,at(knuckle,0,-.016),toe},1)
end
end
if water then fan(foot,toes,leg)
else
path(leg,{foot,at(foot,-.061,.003),at(foot,-.107,-.028)},2)
if turkey or hen then stroke(mix(foot,ankle,.283),at(foot,-.083,.104),leg)end
end
end
return
end
if wing then
local owl=name=="Owl"
local falcon=name=="Falcon"
local parrot=name=="Cockatoo" or name=="Parrot" or name=="Parakeet"
local eagle=name=="Eagle" or name=="Hawk" or name=="Caracara" or name=="Osprey"
local raptor=eagle or owl or name=="Vulture"
local fork=name=="Frigatebird" or name=="Tern"
local ocean=fork or name=="Gull" or name=="Gannet"
local crest=name=="Cockatoo" or name=="Cardinal" or name=="Jay"
local corvid=name=="Crow" or name=="Jay"
local seed=name=="Finch" or name=="Sparrow" or name=="Cardinal" or name=="Chickadee"
local hook=parrot or raptor or falcon
local w=if bat then .131 elseif owl or parrot or seed then .251 elseif ocean then .148 else .202
local r=if owl then .25 elseif seed or parrot then .181 elseif ocean or name=="Vulture" then .109 else .142
local bill=if bat then .153 elseif name=="Woodpecker" or ocean then .365 elseif corvid then .31
elseif hook or name=="Mockingbird" then .287 else .246
local neck=measured(4,head(-.217,-.052),.163)
tube({{pos(-.118,0),.051,.036,"Pelvis"},{pelvis,.096,.071,"Pelvis"},{pos(.205,-.016),w*.833,w*.807},
{measured(2,pos(.381,-.024),.138),w,w*1.101},{measured(3,pos(.568,.01),.147),w*.937,w},
{pos(.701,.031),w*.786,w*.797},{neck,.094,.113}},"Torso",10)
local dip=if hook then -.145 else -.046
local reach=if parrot then .064 elseif hook then .037 else 0
tube({{neck,.096,.119},{head(-r*.73,-.019),r*.827,r},{skull,r,r},
{head(r*.67,-.014),r*.76,r*.782},{head(r*.92,-.022),r*.498,r*.431},
{head(bill*.865+reach,-.028),if hook then .049 else .026,if hook then .062 else .023},
{head(bill,dip),if bat then .038 else .005,.009}},"Head",8)
local tail=if bat then .197 elseif owl then .334 elseif seed or name=="Pigeon" then .453
elseif name=="Mockingbird" or name=="Parakeet" or name=="Jay" then 1.064
elseif fork then .568 elseif falcon or raptor then .717 else .794
local tip=measured(21,pos(-tail,-.04),.408)
local span=if bat then 1 elseif owl then .92 elseif eagle or ocean then 1.32 elseif raptor then 1.158
elseif seed then .686 elseif parrot or name=="Robin" then .779 else .907
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local arm,leg=side.." arm",side.." leg"
if owl then
local brow=head(.107,.066,s*.18)
eye(brow,.083,s)
fan(head(-.088,.137,s*.104),{head(-.12,.315,s*.196),head(.015,.184,s*.17),brow},"Head")
else eye(head(.049,.036,s*r*.852),if raptor then .043 else .032,s)end
if crest then
local h=if name=="Cockatoo" then .347 else .271
fan(head(.094,.084,s*.075),{head(-.048,h*.923,s*.05),head(-.154,h,s*.063),
head(-.226,h*.866,s*.036),head(-.146,.119,s*.08)},"Head")
end
if bat then
local ear=head(-.036,.035,.12*s)
fan(ear,{at(ear,-.093,.041,s*.024),at(ear,-.112,.169,s*.038),at(ear,-.064,.226,s*.044),
at(ear,.011,.212,s*.037),at(ear,.052,.09,s*.028),at(ear,.032,-.013)},"Head")
else
path("Head",{head(.106,-.048,s*.062),head(.851*bill+reach,-.056,s*.024),head(bill,dip)},2)
for k=0,4 do
local a=pos(.078,.012,s*k*.018)
local b=at(tip,(if fork then -.025 elseif raptor then .012 else .007)*k*k,.013*k,s*(if raptor or fork then .083 else .054)*k)
local q=at(b,.041,0,s*.054)
path("Tail",{a,b,q,a},1)
link(mix(a,b,.595),mix(a,q,.595),"Tail",0)
end
end
local j,k=6+(i-1)*3,12+(i-1)*4
local root=measured(j,pos(.646,.047,s*.132),.26)
local elbow=measured(j+1,pos(.327,.156,s*.479*span),.41)
local wrist=measured(j+2,pos(if ocean then .882 else .691,.214,s*.993*span),.614)
local backsweep=if ocean or falcon then .902 elseif raptor then .126 else .401
local outer=at(wrist,-backsweep,if owl or parrot then .226 else -.117,s*1.066*span)
tube({{root,.073},{elbow,.055},{wrist,.043},{mid(wrist,outer),.024},{outer,.004}},arm,6)
local heel=measured(k+1,pos(.034,-.132,s*.122),.288)
local foot=measured(k+2,pos(-.14,-.109,s*.157),.274)
limb(measured(k,pos(.213,-.068,s*.082),.193),heel,leg,.033,.021)
limb(heel,foot,leg,.021,.014)
for f=-1,1 do
local toe=at(foot,-.097,-.021,f*.04)
stroke(foot,toe,leg)
if raptor or falcon then path(leg,{toe,at(toe,.025,-.051),at(toe,.059,-.046)},2)end
end
if bat then
fan(tip,{foot,pelvis},"Tail")
local prev=foot
for n=0,4 do
local t=n/4
local out=at(mix(pos(-.042,-.061,s*.527),outer,t),-.419*math.sin(t*math.pi),-.103*math.sin(t*math.pi))
local peak=at(mid(prev,out),.092,.027)
path(arm,{prev,peak,out},1)
local hinge=at(mix(wrist,out,.459),-.038,.056)
path(arm,{wrist,hinge,out},2)
link(hinge,peak,arm,0)link(wrist,peak,arm,0)
prev=out
end
fan(root,{foot,elbow,wrist},arm)
stroke(wrist,at(wrist,.137,.031,.09*s),arm)
else
local slots=raptor and not owl
local last,prev
for n=0,16 do
local t=n/16
local base=if n<4 then mix(root,elbow,n/4)elseif n<8 then mix(elbow,wrist,(n-4)/4)else mix(wrist,outer,(n-8)/9)
local x=math.sin(math.pi*t)
local f=if slots then .77 elseif ocean or falcon then .034 elseif owl then .612 else .414
local lead=if slots then .031*math.sin(n*1.76)else 0
local out=at(mix(pos(.041,-.077,s*.157),outer,t),-f*x,-.058*x,s*span*x*(.32+lead))
local u=if slots and n>9 then .027 else .048
local edge=at(out,.025,-.003,s*span*u)
local rib=at(mix(base,edge,.514),-.039,.056)
local peak=at(mid(out,edge),-.038,0,s*(if slots and n>9 then .109 else .027))
path(arm,{base,out,peak,edge,rib,base},1)
if last then
local tuck=if slots and n>9 then .28 elseif n>8 then .093 else .032
path(arm,{prev,mix(mid(prev,out),base,tuck),out},2)
link(last,rib,arm,1)
end
last,prev=rib,edge
end
end
end
return
end
if kind=="insect" or(kind=="crab" and name~="Crab")then
local fly,spider,claws=name=="Fly",name=="Tarantula",name=="Crawfish"
if kind=="crab" then
local rings={}
for i=0,6 do
local t=i/6
rings[i+1]={pos(-.91+.98*t,-.17*(1-t)^2),.124+.092*t,.079+.083*t}
end
tube(rings,"Tail",8)
tube({{pelvis,.214,.163,"Pelvis"},{pos(.26,.017),.251,.192},{pos(.65,.011),.267,.208},
{skull,.126,.116},{head(.17,-.03),.013,.021}},"Torso",10)
else
oval(pelvis,"Pelvis",.492,.299,.337,9)
oval(pos(.653,0),"Torso",.366,.237,.278,8)
if fly then oval(skull,"Head",.201,.222,.311,8)end
end
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local arm,leg=side.." arm",side.." leg"
if fly then
oval(head(.053,.046,s*.19),"Head",.165,.179,.149)
fan(pos(.752,.182,.17*s),{pos(.26,.35,.847*s),pos(-.295,.446,1.16*s),
pos(-.523,.415,1.11*s),pos(-.564,.389,.898*s),pos(-.235,.337,.529*s),pos(.352,.264,.327*s)},arm)
limb(head(.12,-.127),head(.234,-.301),"Head",.052,.027)
elseif spider then
eye(head(-.077,.137,s*.087),.041,s)
limb(head(-.048,-.079,s*.091),head(.04,-.227,s*.052),"Head",.073,.011)
tube({{head(-.113,-.064,s*.166),.054},{head(.171,-.081,s*.243),.049},
{head(.253,-.211,s*.213),.032}},"Head",5)
else
local base=pos(-.887,-.159)
fan(base,{at(base,-.166,0,s*.266),at(base,-.313,-.034,s*.294),at(base,-.38,-.06,s*.161),
at(base,-.322,-.089,s*.079),at(base,-.367,-.108)},"Tail")
oval(head(0,.092,s*.108),"Head",.052,.053,.047)
local reach=if claws then .843 else 1.811
tube({{head(.011,.024,s*.088),.032},{head(.21,.112,s*.167),.022},
{head(reach*.62,.221,s*.42),.015},{head(reach,.179,s*.791),.003}},"Head",5)
if claws then
local hand=head(.163,-.055,s*.555)
tube({{pos(.695,-.095,.177*s),.071},{head(-.207,-.123,s*.603),.053},
{hand,.129,.084},{at(hand,.17,0),.089,.059}},arm,7)
for k=-1,1,2 do
limb(at(hand,.151,0,k*.061),at(hand,.423,0,k*.127),arm,.06,.011)
end
end
end
local n=if fly then 3 elseif name=="Lobster" then 5 else 4
local r=if spider then .063 elseif fly then .023 else .039
local span=if spider then 1.4 elseif fly then .89 else .709
for k=1,n do
local t=(2*k-n-1)/(n-1)
local g=if not fly and t>0 and not claws then arm else leg
local x=if kind=="crab" then .454 else .633
local reach=span*(1-.38*t*t)
tube({{pos(x+.225*t,-.07,s*.168),r},{pos(x+.43*t,-.037,s*reach*.53),r*.868},
{pos(x+.64*t,span*.174,s*reach*.714),r},{pos(x+span*t,-.225,s*reach),r*.56},
{pos(x+span*1.155*t,-.422,s*(reach+.133)),.007}},g,5)
end
end
return
end
if kind=="crab" then
tube({{pos(-.063,0),.413,.076,"Pelvis"},{pelvis,.588,.127,"Pelvis"},{pos(.233,.023),.739,.181},
{pos(.551,.027),.817,.203},{pos(.762,.036),.751,.176},{pos(.893,.043),.607,.138},
{skull,.419,.078}},"Torso",12,true)
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local arm,leg=side.." arm",side.." leg"
local j=6+(i-1)*3
local a=measured(j,pos(.622,0,s*.541),.343)
local b=measured(j+1,pos(.844,.021,s*1.078),.444)
local claw=measured(j+2,pos(1.223,.107,s*.921),.433)
local r=if i==1 then .208 else .177
limb(a,b,arm,.154,.114,6)
tube({{b,.119},{mix(b,claw,.566),r,r*1.231},{claw,r,r*1.167},
{at(claw,.091,0,-s*.071),r*.763,r*.91}},arm,8)
for k=-1,1,2 do
local toe=at(claw,.276,k*.16,-s*.187)
tube({{at(claw,.046,.089*k),.084},{toe,.06},{at(toe,.135,-k*.112,-s*.136),.007}},arm,6)
end
local dot=head(-.012,.117,s*.317)
limb(head(-.089,.044,s*.311),dot,"Head",.038,.041)
oval(dot,"Head",.081,.071,.071)
eye(at(dot,.067,.012,s*.028),.032,s)
for k=1,4 do
local a=(k-2.5)*.211
local root=pos(.313+a,-.016,s*.521)
local tip=pos(.315+2.337*a,.132,s*1.211)
tube({{root,.079},{mix(root,tip,.41),.105,.079},{tip,.059},{at(tip,a*.421,-.146,s*.253),.043},
{at(tip,a*.678,-.464,s*.418),.008}},leg,5)
end
end
return
end
if kind=="ray" then
local manta=name=="Ray"
tube({{pelvis,.079,.055,"Pelvis"},{pos(.178,.017),.234,.083},{pos(.449,.032),.368,.142},
{pos(.682,.039),.354,.148},{head(-.123,.022),.262,.109,"Head"},{skull,.139,.059,"Head"}},"Torso",10,true)
tail({{pelvis,.047},{measured(20,pos(-.235,0),.146),.029},{measured(24,pos(-.757,-.088,.102),.372),.016},
{measured(25,pos(-1.153,-.124,.196),.412),.009},{measured(21,pos(-1.548,-.091,.466),.683),.003}})
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local g=side.." arm"
local j=6+(i-1)*3
local tip=measured(j+2,pos(if manta then .321 else .466,.203,s*(if manta then 1.409 else .945)),.514)
local prev
for k=0,10 do
local t=k/10
local a=if manta then .062 else -.104
local x=if k==10 then .041 else(1-t)^.694
local o=at(mix(pos(.483,0,s*.158),tip,t),a*math.sin(t*math.pi),-.161*math.sin(t*math.pi))
local row={}
for n=1,8 do
local q=n*math.pi/4
row[n]=at(o,.487*x*math.cos(q),.085*x*math.sin(q))
if prev then link(prev[n],row[n],g,1)end
end
path(g,row,0,true)prev=row
end
if manta then
tube({{head(-.126,.026,s*.207),.102,.064},{head(.041,-.02,s*.234),.064,.051},
{head(.238,-.078,s*.181),.027,.019}},"Head",6)
end
eye(head(-.144,.11,.177*s),.024,s)
end
return
end
if aqua then
local bill=name=="Sailfish" or name=="Swordfish"
local long=bill or name=="Gar" or name=="Barracuda" or name=="Pickeral" or name=="Mackerel"
local disk=name=="Bluegill" or name=="Spadefish" or name=="Sunfish" or name=="Permit" or name=="Damselfish"
local tuna=name=="Tuna" or name=="Jack"
local lion,mahi,snake=name=="Lionfish",name=="Dolphinfish",name=="Frankenfish"
local dolphin=name=="Dolphin"
local giant=whale or manatee
local hammer=variant:find("hammerhead",1,true)
local h=if disk then .336 elseif manatee then .282 elseif giant then .253 elseif long then .112 elseif tuna then .224 elseif shark then .186
elseif name=="Grouper" then .264 elseif name=="Herring" then .134 else .167
local w=if disk then .077 elseif giant then .227 elseif shark then .15 elseif dolphin then .133
elseif long then .078 elseif name=="Catfish" then .133 else .111
if lion then h,w=.271,.149 elseif snake then h,w=.143,.138 elseif mahi then h,w=.205,.081 end
local caudal=if giant then -.486 elseif shark or dolphin or snake then -.593 else -.358
local root=measured(21,pos(caudal,0,.023),.328)
local depth=if giant then .041 elseif dolphin then .033 elseif shark then .048 else h*.287
local snout=if bill then .588 elseif name=="Gar" then .342 elseif dolphin then .226 elseif shark then .186
elseif name=="Barracuda" then .186 else .136
local jaw=if manatee then .655 elseif giant or shark then .759 elseif dolphin then .369 elseif long then .431 else .591
if lion then jaw,snout=.793,.161 elseif snake then jaw,snout,depth=.554,.204,.081
elseif mahi then jaw,snout=.851,.124 end
local neck=measured(4,pos(.838,0),.15)
local brow=if mahi then .074 else 0
tube({{root,if fish or shark then .026 else .082,depth,"Tail"},
{measured(20,mix(root,pelvis,.49),.179),w*.416,h*.372,"Tail"},
{pelvis,w*.552,h*.613,"Pelvis"},{pos(.146,.017),w*.736,h*.821,"Pelvis"},
{measured(2,pos(.312,.018),.139),w*.896,h*.964},{pos(.5,.011),w,h},
{measured(3,pos(.672,0),.139),w*1.017,h*.996},{neck,w*.916,h*(if whale then .963 else .852)},
{head(-.076,.004),w*.884,h*(if whale then .921 else .729),"Head"},
{at(skull,0,brow*.42),w*(if hammer then 1.274 else jaw),h*jaw,"Head"},
{head(snout*.42,-.011+brow*.55),w*jaw*.863,h*jaw*.817+brow*.427,"Head"},
{head(snout*.881,-.022),w*jaw*.631,h*jaw*.399,"Head"},
{head(snout,-.019),if bill then .004 else w*jaw*.341,if bill then .004 else h*jaw*.214,"Head"}},"Torso",12)
for i,side in ipairs(sides)do
local s=if i==1 then 1 else -1
local g=side.." arm"
local j=6+(i-1)*3
local fin=measured(j,pos(.691,-h*.223,s*w*.85),.19)
local endpt=measured(j+2,at(fin,if fish then -.313 else -.396,-.127,s*(if fish then .139 else .362)),.276)
if manatee then
local pad=measured(j+2,at(fin,-.098,-.292,s*.206),.19)
tube({{fin,.079,.071},{mid(fin,pad),.094,.054},{pad,.105,.04},
{at(pad,-.071,-.059),.079,.028},{at(pad,-.082,-.078),.021,.014}},g,8)
oval(head(.102,-.043,s*.062),"Head",.092,.099,.076)
eye(head(.158,.034,s*.061),.013,s)
for k=1,4 do
local o=head(.149,-.033*k,s*.101)
link(o,at(o,.046,-.017,s*.03),"Head",1)
end
elseif lion then
local fanRays={}
for k=0,12 do
local t=k*math.pi/18
local tip=at(fin,-.54*math.cos(t),-.445*math.sin(t)+.041,s*(.311+.209*math.sin(t)))
table.insert(fanRays,mix(fin,tip,.8))
stroke(fin,tip,g)
end
fan(fin,fanRays,g)
local eye=head(-.061,h*.254,s*w*.829)
path("Head",{eye,at(eye,-.028,.176),at(eye,-.039,.237)},2)
else
fan(fin,{at(fin,.063,0),at(mid(fin,endpt),.063,-.025,s*.052),endpt,at(mid(fin,endpt),-.103,.031),
at(fin,-.186,-.031,-s*.016)},g)
end
if hammer then
local tip=head(.031,0,s*.389)
tube({{skull,.092,.093},{mid(tip,skull),.067,.062},{tip,.116,.059}},"Head",7)
eye(at(tip,.042,.039,s*.051),.021,s)
else eye(head(-.061,h*.254,s*w*.829),if fish then .024 else .015,s)end
path("Head",{head(-.091,-.036,s*w*.838),head(.042,-.044,s*w*jaw*.907),head(snout*.93,-.023,s*w*jaw*.39)},2)
if name=="Catfish" then
for n=1,3 do
local o=head(.096,-.01*n,s*.031)
path("Head",{o,at(o,-.083,-.031,s*n*.072),at(o,-.295,-.066,s*n*.109)},1)
end
end
if shark or fish then
local o=pos(.253,-.743*h,s*w*.403)
fan(o,{at(o,.127,0),at(o,-.164,-.137,s*.122),at(o,-.091,-.014)},side.." leg")
for j=1,if shark then 5 else 1 do
local a=.819-.024*j
path("Head",{pos(a,h*.427,s*w*.862),pos(a-.021,0,s*w*.992),pos(a,-h*.532,s*w*.843)},1)
end
end
local axis=if shark or fish then up else left
local amount=if shark and i==1 then .404 elseif giant or tuna or mahi then .322 else .247
local function tip(a,b)return shift(at(root,a,0),axis,s*b*amount*scaled)end
if manatee then
if i==1 then
tube({{root,.084,.043},{at(root,-.114,.004),.207,.052},{at(root,-.226,.009),.239,.049},
{at(root,-.328,.021),.215,.036},{at(root,-.409,.034),.125,.018},{at(root,-.433,.04),.024,.006}},"Tail",12,true)
end
elseif snake or lion then
local rays={}
for k=0,7 do
local t=k*.157
table.insert(rays,tip(-.249*math.cos(t),math.sin(t)*(if lion then 1 else .667)))
end
table.insert(rays,tip(0,.269))
fan(root,rays,"Tail")
elseif mahi then
fan(root,{tip(.007,.101),tip(-.032,.297),tip(-.297,1),tip(-.207,.475),tip(-.105,0)},"Tail")
else
local d=if shark and i==1 then -.426 elseif tuna then -.284 else -.196
fan(root,{tip(-.073,.524),tip(d,1),tip(d*.816,.556),tip(if tuna then -.061 else -.114,0)},"Tail")
end
end
if lion then
for k=0,12 do
local t=k/12
local a=pos(.059+.748*t,h*(.62+.103*t))
local peak=at(a,-.21+.242*t,.155+.27*math.sin(t*2.7))
path("Torso",{a,peak,at(a,.038,0)},2)
end
elseif snake or mahi then
for s=-1,1,2 do
local last
for k=0,19 do
local t=k/19
local x=caudal+.056+t*((if s<0 then .237 elseif snake then .675 else .856)-caudal)
local bottom=if snake then .417 else .211
local rib=bottom+(.799-bottom)*math.clamp((x-caudal)/(.304-caudal),0,1)
local a=pos(x,s*h*rib)
local rise=math.sin(t*math.pi)^.57
local b=at(a,-.067*rise,s*rise*(if mahi and s>0 then .166+t^5*.241 else .093))
if last then stroke(last,b,"Torso")end
link(at(a,0,-s*.038),b,"Torso",1)
last=b
end
end
elseif not manatee then
local sail=name=="Sailfish"
local top=if sail then .365 elseif shark or whale then .254 elseif tuna then .191 else .126
local fin={}
for n=0,10 do
local t=n/10
local peak=if sail then 1-(2*t-1)^4 elseif fish and not tuna then math.sin(math.pi*t)^.65 else 1-math.abs(2*t-1)
local x=if sail then t*.744 else .146+.457*t-peak*(if fish then .074 else .157)
local a=pos(x,h*(.696+.288*t)+top*peak)
table.insert(fin,a)
end
fan(pos(.378,h*.836),fin,"Torso")
if shark or tuna or bill then
for i=1,if shark then 1 else 6 do
local o=pos(.043-i*.039,h*(.697-.037*i))
fan(o,{at(o,-.044,0),at(o,-.063,if shark then .07 else .03),at(o,.015,0)},"Torso")
end
end
end
end
end
local function crossing(point,dir)
local lo,hi=math.huge,-math.huge
local function dot(a,b)return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]end
return function(a,b,c)
if not a then
if lo<-.008 and hi>=-.035 and hi-lo>.012 then return{lo,hi}end
return
end
local u,v=diff(b,a),diff(c,a)
local h=cross(dir,v)
local det=dot(u,h)
if math.abs(det)<1e-9 then return end
local offset=diff(point,a)
local x=dot(offset,h)/det
if x<-.00001 or x>1.00001 then return end
local q=cross(offset,u)
local y=dot(dir,q)/det
if y<-.00001 or x+y>1.00001 then return end
local t=dot(v,q)/det
lo,hi=math.min(lo,t),math.max(hi,t)
end
end
local function construct(pose,animal,region,tag,projectile)
local p,bearing=decode(pose,animal)
local name=species(animal)
local kind=rigs[name]
local actual=p~=nil and p~=neutral
if not p then
if not kind then return end
local high=if name=="Deer" then .472 elseif name=="Cattle" then .1
elseif kind=="wing" then .28 elseif kind=="mammal" then .197 else .008
p={v(0,0,0),v(.31,.025,if kind=="long" then -.25 else 0),v(.63,0,0),v(.79,high*.66,0),if kind=="bell" then v(0,1,0)else v(1,high,0)}
end
local nodes,edges={},{}
local function node(a)
if not a.id then nodes[#nodes+1]=a a.id=#nodes end
return a.id
end
local q={}
for i,a in pairs(p)do q[i]=v(a[1],a[2],a[3])end
p=q
local function link(a,b,group,grade)
if a and b then
local l,r=node(a),node(b)
edges[#edges+1]={l,r,group and group==region,grade or 1}
end
end
local shoulder=if p[6]and p[9]then mid(p[6],p[9])else p[3]or mid(p[1],p[5])
local up=unit(diff(shoulder,p[1]))
local side=if p[6]and p[9]then unit(diff(p[6],p[9]))else worldX
local front=unit(cross(side,up))
local width=if p[6]and p[9]then len(diff(p[6],p[9]))else 0
local size=if animal then len(diff(p[5],p[1]))else math.clamp(width/.394,.74,1.35)
local point=actual and region and((not animal and p[28])or p[joint(tag)]or(extra[tag]and p[23]))
local segment
local function shell(a,b,group,profile,n,reference)
if not a or not b then return end
local axis=diff(b,a)
if len(axis)<.002 then return end
local axisY=unit(axis)
local axisX=cross(axisY,reference or front)
if len(axisX)<.1 then axisX=cross(axisY,if math.abs(axisY[1])<.8 then worldX else worldZ)end
axisX=unit(axisX)
local axisZ=cross(axisX,axisY)
local test=projectile and not animal and group==region and point and p[22]and crossing(point,p[22])
local prev
for index,s in ipairs(profile)do
local row={}
local center=shift(shift(a,axis,s[1]),axisZ,(s[4]or 0)*size)
for i=1,n do
local angle=2*math.pi*(i-1)/n
local t=shift(shift(center,axisX,s[2]*size*math.cos(angle)),axisZ,s[3]*size*math.sin(angle))
row[i]=t
if prev then link(prev[i],t,group,1)end
if i>1 then link(row[i-1],t,group,0)end
end
link(row[n],row[1],group,0)
if test then
for i=1,n do
local j=i%n+1
if prev then
test(prev[i],row[i],row[j])
test(prev[i],row[j],prev[j])
end
if index==1 or index==#profile then test(center,row[i],row[j])end
end
end
prev=row
end
if test then
local span=test()
if span and(not segment or span[2]>segment[2])then segment=span end
end
end
local function result()
local source=bearing or p[22]
local estimate
if animal and region and not point and source then
estimate=between(p,tag)
if not estimate then
local count=0
local sum=v(0,0,0)
for _,e in ipairs(edges)do
if e[3]then
count+=1
sum=shift(sum,mid(nodes[e[1]],nodes[e[2]]),1)
end
end
if count>0 then estimate=shift(v(0,0,0),sum,1/count)end
end
end
if point then
local radius=size*(if animal then .17 else .125)
for _,edge in ipairs(edges)do
if edge[3]then
local a,b=nodes[edge[1]],nodes[edge[2]]
edge[3]=len(diff(a,point))<=radius or len(diff(b,point))<=radius
end
end
end
local partial=actual and kind and(not p[2]or not p[3]or(kind=="mammal" or kind=="reptile" or kind=="frog"
or kind=="wing" or kind=="shell")and not(p[6]and p[8]and p[9]and p[11]and p[12]and p[14]and p[16]and p[18]))
local anchor=point or estimate
return{nodes=nodes,edges=edges,hit=if anchor then node(anchor)else nil,actual=actual,partial=partial,segment=segment,
source=if anchor then source else nil,kind=viewKind(name,kind),estimated=estimate~=nil}
end
if animal then
wildlife(p,name,kind,size,shell,link,actual,if type(animal)=="string" then animal:lower()else "")
return result()
end
local function bone(a,b,g)
link(a,b,g,2)
end
local neck=p[4]or mid(shoulder,p[5])
local pelvis=p[1]
local spine=pelvis
for i=2,4 do
if p[i]then bone(spine,p[i],"Torso")spine=p[i]end
end
bone(spine,p[5],"Head")
bone(shoulder,neck,"Torso")
bone(shoulder,p[3],"Torso")
bone(p[12],p[16],"Pelvis")
do
shell(pelvis,shoulder,"Torso",{{.06,.127,.094},{.29,.118,.091},{.5,.15,.11},{.73,.176,.119,.01},{.94,.192,.093},{1.10,.069,.065}},10)
shell(pelvis,shoulder,"Pelvis",{{-.19,.08,.063},{-.07,.137,.095},{.08,.13,.097}},8)
local vertical=unit(diff(p[5],neck))
local facing=unit(cross(side,vertical))
local cap=shift(p[5],vertical,.112*size)
shell(neck,cap,"Head",{{.15,.043,.054,.03},{.32,.077,.095,.02},{.58,.087,.108},{.8,.079,.098},{.98,.036,.042}},10)
shell(shoulder,neck,"Head",{{0,.069,.061},{1,.052,.057}},8)
local function facePoint(x,y,z)
return shift(shift(shift(p[5],side,x*size),vertical,y*size),facing,z*size)
end
local chin=facePoint(0,-.084,.085)
for s=-1,1,2 do
local last
for i=0,8 do
local a=i*math.pi/4
local point=facePoint(s*(.036+.023*math.cos(a)),.013+.017*math.sin(a),.107-.009*math.cos(a))
link(last,point,"Head",1)last=point
end
local jaw=facePoint(.059*s,-.062,.046)
link(jaw,chin,"Head",2)link(jaw,facePoint(.071*s,-.006,.008),"Head",1)
link(shift(shoulder,front,.071*size),if s==1 then p[6]else p[9],"Torso",2)
end
for i=1,6 do
local t=.44+i*.075
local origin=shift(pelvis,diff(shoulder,pelvis),t)
for s=-1,1,2 do
local last=shift(origin,front,-.086*size)
for k=1,5 do
local angle=k*math.pi/5
local r=shift(shift(shift(origin,side,s*(.112+.024*math.sin(i*.48))*size*math.sin(angle)),front,-.09*size*math.cos(angle)),up,-.025*size*math.sin(angle))
link(last,r,"Torso",0)last=r
end
end
end
end
for n,limb in ipairs(sides)do
local a,b=6+(n-1)*3,12+(n-1)*4
local arm=limb.." arm"
local leg=limb.." leg"
bone(shoulder,p[a],arm)
bone(p[a],p[a+1],arm)bone(p[a+1],p[a+2],arm)
bone(pelvis,p[b],"Pelvis")
bone(p[b],p[b+1],leg)bone(p[b+1],p[b+2],leg)bone(p[b+2],p[b+3],leg)
shell(p[a],p[a+1],arm,{{-.05,.038,.045},{.25,.051,.054},{.96,.031,.03}},6)
shell(p[a+1],p[a+2],arm,{{0,.032,.031},{.29,.041,.04},{1,.022,.022}},6)
shell(p[b],p[b+1],leg,{{-.07,.056,.07},{.24,.079,.081},{.66,.058,.065},{1,.044,.049}},6)
shell(p[b+1],p[b+2],leg,{{0,.045,.042},{.29,.054,.06,-.01},{.72,.033,.04},{1,.027,.03}},6)
shell(p[b+2],p[b+3],leg,{{0,.032,.04},{.61,.047,.031},{1.18,.045,.023}},6,up)
local wrist=p[a+2]
local palm=unit(diff(wrist,p[a+1]))
local knuckles=shift(wrist,palm,.088*size)
local spread=unit(cross(palm,front))
shell(wrist,knuckles,arm,{{0,.019,.022},{.46,.031,.028},{1,.039,.016}},6)
for k=1,4 do
local root=shift(knuckles,spread,(k-2.5)*.017*size)
local tip=shift(root,palm,(.084-.009*math.abs(k-2))*size)
link(root,shift(tip,spread,(k-2.5)*.006*size),arm,1)
end
link(mid(wrist,knuckles),shift(knuckles,spread,(if n==1 then -.06 else .06)*size),arm,1)
end
return result()
end
local cache
local cool={{.24,.48,.44},{.31,.60,.54},{.38,.70,.57},{.46,.79,.62},{.59,.90,.71},{.70,.98,.76},{.91,1,.88}}
local warm={{.43,.30,.11},{.65,.44,.14},{.83,.56,.18},{1,.69,.20},{1,.78,.24},{1,.86,.4},{1,.94,.69}}
local hot={{.39,.105,.12},{.58,.16,.15},{.78,.19,.17},{.93,.24,.22},{1,.33,.29},{1,.46,.42},{1,.70,.58}}
local canvas={.036,.069,.092}
local grid={.068,.126,.158}
local bracket={.22,.42,.46}
local function clip(a,b,u,v,x,y,r,t)
if a>=x and a<=r and b>=y and b<=t and u>=x and u<=r and v>=y and v<=t then return a,b,u,v end
local dx,dy=u-a,v-b
local lo,hi=0,1
if dx==0 then if a<x or a>r then return end
else
local l,h=(x-a)/dx,(r-a)/dx
lo,hi=math.max(lo,math.min(l,h)),math.min(hi,math.max(l,h))
end
if dy==0 then if b<y or b>t then return end
else
local l,h=(y-b)/dy,(t-b)/dy
lo,hi=math.max(lo,math.min(l,h)),math.min(hi,math.max(l,h))
end
if hi>=lo then return a+lo*dx,b+lo*dy,a+hi*dx,b+hi*dy end
end
local function elevation(kind)
return if kind=="wing" or kind=="ray" or kind=="crab" or kind=="insect" then .68
elseif kind=="shell" or kind=="frog" or kind=="Manatee" then .36
elseif kind=="long" or kind=="reptile" then .39 else .148
end
function F.openAngle(record,animal)
local name=species(animal)
local kind=viewKind(name,rigs[name])
local preferred=if name=="Turkey" or name=="Peafowl" then .72 elseif kind=="shell" or kind=="Manatee" or kind=="reptile" then -.72 elseif kind=="wing" then -.26 else .38
if not record or not record.region or not record.pose then return preferred end
local p,relative=decode(record.pose,animal)
local d=relative or(p and p[22])
if not d then return preferred end
local tilt=elevation(kind)
local rise=math.sqrt(1-tilt*tilt)
local function depth(a)
return math.abs(rise*(d[3]*math.cos(a)-d[1]*math.sin(a))+tilt*d[2])
end
if depth(preferred)<.72 then return preferred end
local best,score=preferred,math.huge
for i=-9,9 do
local a=i*.1
local cost=depth(a)^2+.24*(math.abs(a)-math.abs(preferred))^2
if cost<score then best,score=a,cost end
end
return best
end
local function project(model,cx,cy,w,h,yaw,zoom,ox,oy,k)
local c,s=math.cos(yaw),math.sin(yaw)
local tilt=elevation(model.kind)
local rise=math.sqrt(1-tilt*tilt)
local low,high,left,right,near,far=math.huge,-math.huge,math.huge,-math.huge,-math.huge,math.huge
for _,a in ipairs(model.nodes)do
local z=a[3]*c-a[1]*s
a.u=a[1]*c+a[3]*s
a.v=-rise*a[2]+tilt*z
a.d=rise*z+tilt*a[2]
low,high=math.min(low,a.v),math.max(high,a.v)
left,right=math.min(left,a.u),math.max(right,a.u)
far,near=math.min(far,a.d),math.max(near,a.d)
end
local focus=if model.hit then model.nodes[model.hit]else nil
local src=model.source
local du,dv,projection
if src and focus then
du=src[1]*c+src[3]*s
dv=-rise*src[2]+tilt*(src[3]*c-src[1]*s)
projection=math.sqrt(du*du+dv*dv)
local d=.20*math.max(right-left,high-low)/math.max(.12,projection)
local u,b=focus.u+du*d,focus.v+dv*d
left,right=math.min(left,u),math.max(right,u)
low,high=math.min(low,b),math.max(high,b)
end
local scale=math.min((w-32)/math.max(.001,right-left),(h-32)/math.max(.001,high-low))*zoom
local mx,my=(left+right)*.5,(low+high)*.5
if focus and zoom>1 then
local t=math.min(1,(zoom-1)*1.25)
mx+=(focus.u-mx)*t my+=(focus.v-my)*t
end
for _,a in ipairs(model.nodes)do
a.u=cx+(a.u-mx)*scale a.v=cy+(a.v-my)*scale
if k then a.px=ox+a.u*k a.py=oy+a.v*k end
end
local span=math.max(.001,near-far)
local bands=model.bands
if not bands then
bands={}
for i=1,14 do bands[i]={}end
model.bands=bands
end
for _,b in ipairs(bands)do table.clear(b)end
local x,y=cx-w*.5,cy-h*.5
local fitted=zoom==1 and w>=32 and h>=32
for _,e in ipairs(model.edges)do
local a,b=model.nodes[e[1]],model.nodes[e[2]]
local depth=((a.d+b.d)*.5-far)/span
local i=math.clamp(math.floor(depth*6)+e[4],1,7)+(if e[3]then 7 else 0)
if not k and fitted then
e[5],e[6],e[7],e[8]=a.u,a.v,b.u,b.v
elseif not k then
e[5],e[6],e[7],e[8]=clip(a.u,a.v,b.u,b.v,x+6,y+6,x+w-6,y+h-6)
if not e[5]then continue end
end
table.insert(bands[i],e)
end
model.du,model.dv,model.projection=du,dv,projection
model.scale=scale
model.cx,model.cy,model.w,model.h,model.yaw,model.zoom=cx,cy,w,h,yaw,zoom
model.ox,model.oy,model.k=ox,oy,k
end
function F.draw(line,dot,rect,x,y,w,h,record,animal,dead,yaw,zoom,stroke,ox,oy,k)
local pose,region,tag=record.pose,record.region,record.bone
if not cache or pose~=cache.pose or region~=cache.region or tag~=cache.tag or animal~=cache.animal or record.projectile~=cache.projectile then
cache={pose=pose,region=region,tag=tag,animal=animal,projectile=record.projectile,
model=construct(pose,animal,region,tag,record.projectile)}
end
local model=cache.model
if not model then return end
local large=w>400
local cx,cy=x+w*.5,y+h*.5
if not stroke or zoom~=1 or w<32 or h<32 then stroke,ox,oy,k=nil,nil,nil,nil end
if model.cx~=cx or model.cy~=cy or model.w~=w or model.h~=h or model.yaw~=yaw or model.zoom~=zoom
or model.ox~=ox or model.oy~=oy or model.k~=k then
project(model,cx,cy,w,h,yaw,zoom,ox,oy,k)
end
local src,bands=model.source,model.bands
local focus=if model.hit then model.nodes[model.hit]else nil
local du,dv,projection=model.du,model.dv,model.projection
local color=if dead then hot else warm
local nodes=model.nodes
local thickness=(k or 1)*(if large then 1.25 else 1)
local light,accent,strong=math.max(1,.92*thickness),math.max(1,1.45*thickness),math.max(1,1.85*thickness)
for i,band in ipairs(bands)do
local tint=if i>7 then color[i-7]else cool[i]
if stroke then
local r,g,b=tint[1],tint[2],tint[3]
local px=if i>7 then accent else light
for _,e in ipairs(band)do
local a,c=nodes[e[1]],nodes[e[2]]
stroke(a.px,a.py,c.px,c.py,r,g,b,1,if e[4]==2 then strong else px)
end
continue
end
for _,e in ipairs(band)do
local weight=(if e[4]==2 then 1.85 elseif e[3]then 1.45 else .92)*(if large then 1.25 else 1)
line(e[5],e[6],e[7],e[8],tint,weight)
end
end
if src and focus then
local k=(if large then 174 else 73)*math.min(zoom,1.5)/math.max(.12,projection)
local stroke=if large then 3 else 2
for i=0,13 do
local a,b=i/14,(i+.7)/14
local u,v,r,t=clip(focus.u+k*du*a,focus.v+k*dv*a,focus.u+k*du*b,focus.v+k*dv*b,x+8,y+8,x+w-8,y+h-8)
if u then line(u,v,r,t,canvas,stroke+2)line(u,v,r,t,color[7],stroke)end
end
if model.segment then
local a,b=model.segment[1]*model.scale,model.segment[2]*model.scale
local u,v,r,t=clip(focus.u+du*a,focus.v+dv*a,focus.u+du*b,focus.v+dv*b,x+8,y+8,x+w-8,y+h-8)
if u and(u-r)^2+(v-t)^2>1 then
line(u,v,r,t,canvas,7)
line(u,v,r,t,{1,.36,.12},4.5)
line(u,v,r,t,{1,.95,.58},2)
end
end
if large and projection>.12 then
local scale=1/projection
for n=-1,1,2 do
local a,b,u,v=clip(focus.u+du*14*scale,focus.v+dv*14*scale,focus.u+(du*27-dv*7*n)*scale,focus.v+(dv*27+du*7*n)*scale,x+8,y+8,x+w-8,y+h-8)
if a then line(a,b,u,v,color[7],2.7)end
end
end
end
if focus and math.abs(focus.u-cx)<w/2-12 and math.abs(focus.v-cy)<h/2-12 then
local r=if large then 10 else 6
if model.estimated then
for a=-1,1,2 do for b=-1,1,2 do
line(focus.u+r*a,focus.v,focus.u,focus.v+r*b,canvas,5)
line(focus.u+r*a,focus.v,focus.u,focus.v+r*b,color[7],2.5)
end end
else
dot(focus.u,focus.v,r,color[6])dot(focus.u,focus.v,r-2,canvas)dot(focus.u,focus.v,r*.38,color[7])
end
if large and not model.estimated and math.abs(focus.u-cx)<w/2-26 and math.abs(focus.v-cy)<h/2-26 then
for k=-1,1,2 do
line(focus.u+k*13,focus.v,focus.u+k*19,focus.v,color[7],1.65)
line(focus.u,focus.v+k*13,focus.u,focus.v+k*19,color[7],1.65)
end
end
end
return if model.partial then "Partial pose" elseif model.actual then "Recorded pose" else "Reference pose",
src~=nil,focus~=nil and not model.estimated,model.estimated,model.segment~=nil
end
return F
end)()

local Emblems=(function()
local crests={
War={"circle"},
Encounter={"circle",0x3C,0x7E,0x66,0x0E,0x18,0x00,0x18,0x18},-- ?
Bodyguard={"shield",0x18,0x3C,0x3C,0x18,0x00,0x7E,0xFF,0x3C},
Aid={"shield",0x18,0x18,0x18,0xFF,0xFF,0x18,0x18,0x18},
S4S={"rounded",0x66,0x66,0x66,0x7F,0x7F,0x06,0x06,0x06},-- 4
M7={"diamond",0xFF,0xFF,0x07,0x0E,0x1C,0x38,0x70,0x60},-- 7
Kingfishers={"shield",0x18,0x99,0xDB,0xFF,0x7E,0x7E,0x00,0x7E},-- crown
FinalChapter={"circle",0xC3,0xE7,0x7E,0x3C,0x3C,0x7E,0xE7,0xC3},-- crossed bars
Kolt={"hexagon",0xC3,0xC7,0xCE,0xFC,0xFC,0xCE,0xC7,0xC3},-- K
Polilla={"rounded",0x81,0xC3,0xFF,0x7E,0x3C,0x7E,0x66,0x42},-- moth
PTT={"circle",0xFF,0xFF,0x00,0x7E,0x7E,0x00,0x3C,0x3C},-- three stripes
Guardia={"shield",0x7E,0xFF,0xC0,0xDF,0xDF,0xC3,0xFF,0x7E},-- G
Independent={"hexagon",0x18,0x3C,0x66,0xC3,0xC3,0x66,0x3C,0x18},
Vacant={"rounded",0x00,0x00,0x00,0x7E,0x7E,0x00,0x00,0x00},
Crew={"hexagon",0x7F,0x7E,0x7C,0x7E,0x7F,0x60,0x60,0x60},-- pennant
Home={"shield",0x18,0x7E,0xE7,0x81,0x18,0x7E,0xE7,0x81},
Planned={"circle",0x3C,0x3C,0x3C,0x18,0x18,0x00,0x18,0x18},-- raid alert
Takeover={"circle",0x18,0x18,0x18,0x18,0x1C,0x0E,0x07,0x02}
}

local function flags(bg,fg)
local pixels={}
for j=1,24 do
local row={}
local y=j-12.5
for k=1,24 do
local x=k-12.5
local pole=math.abs(math.abs(x)-math.abs(y)*.65)<1.45 and math.abs(y)<11
local a=math.abs(x)+.65*y
local b=y-.65*math.abs(x)
local cloth=a>=0 and a<=8.7 and b>=-11.2 and b<=-4.3
row[k]=if pole or cloth then fg else bg
end
pixels[j]=table.concat(row)
end
return table.concat(pixels)
end
local function draw(id,x,y,r,c,rect,dot,line,pin)
local art=if type(id)=="table" then id else crests[id]
if not art then return end
local shape=art[1]
local dark={.063,.098,.149}
if pin then
local edge={1,.965,.808}
dot(x,y,r+2,edge)
for k=0,3 do
local d=r*(4-k)/7
rect(x-d,y+r*.76+k*r*.14,2*d,r*.18,edge)
end
shape="circle"
end
if shape=="diamond" or shape=="shield" or shape=="hexagon" then
for k=-8,7 do
local d=math.abs(k+.5)/8
local w=if shape=="diamond" then r*1.18*(1-d)elseif shape=="hexagon" then r*math.min(1,1.95-1.62*d)
else r*math.min(1,if k>0 then 1.56-1.47*d else 1.6-.92*d)
rect(x-w,y+k*r/8,2*w,r/8+.45,c)
end
else rect(x-r,y-r,2*r,2*r,c,if shape=="rounded" then r*.42 else r)end
local unit=r*(if shape=="diamond" then .155 elseif shape=="circle" or shape=="shield" then .177 else .195)
for j=1,8 do
local n,first=art[j+1],nil
for k=0,8 do
if k<8 and bit32.extract(n,7-k)==1 then
if not first then first=k end
elseif first then
rect(x+(first-4)*unit,y+(j-5)*unit,(k-first)*unit+.2,unit+.3,dark)
first=nil
end
end
end
end
local function target(x,y,r,white,rect,dot,line)
local red={.83,.19,.24}
dot(x,y,r,red)
dot(x,y,r*.61,white)dot(x,y,r*.45,red)
local p,q=r*.78,r*.34
line(x-p,y,x-q,y,white,r*.12)line(x+q,y,x+p,y,white,r*.12)
line(x,y-p,x,y-q,white,r*.12)line(x,y+q,x,y+p,white,r*.12)
dot(x,y,r*.12,white)
end
local function mask(x,y,r,bg,c,rect,dot,line)
dot(x,y,r,bg)
rect(x-r*.47,y-r*.69,.94*r,1.35*r,c,.43*r)
rect(x-r*.34,y+r*.24,.68*r,.48*r,c,.12*r)
for n=-1,1,2 do
line(x+n*.36*r,y-.22*r,x+n*.08*r,y-.13*r,bg,r*.15)
end
rect(x-r*.23,y+.15*r,.46*r,.16*r,bg,r*.06)
end
return{art=crests,flags=flags,draw=draw,preview=draw,target=target,mask=mask}
end)()

local MapMarkers=(function()
local function allowance(limit)
local used={}
return function(title,plain)
if used[title]then return title end
if limit==0 then return plain end
limit-=1 used[title]=true
return title
end
end
local ownerLabel=allowance(96)
local personLabel=allowance(68)
local guardLabel=allowance(12)
local intelLabel=allowance(48)
local searchLabel=allowance(48)
local loadLabel=allowance(20)
local function mapMarkers(vise,Nav,C,log,S,cfg)
local m={}
local known=S and(S.mapKnown or S.discovered)
local tracker=Nav.BlipTracker.new()
local bridge=vise.gameui or{}
local objective=0x1857A152
local property=0xFA79D23F
local warehouse=0xD6D67A87
local npcTarget=0xBC57CCC5
local clock=0xFCB21626
local scarlet=0xD52D41
local colors={S4S=0xFF75BA,M7=0xFF9E42,Kingfishers=0x45C4FF,FinalChapter=0xBD99FF,
Kolt=0xEDDE5E,Polilla=0x42D9DB,PTT=0xA3DB54,Guardia=0x8A9EFF,Independent=0xDEDBD6,
Crew=0x5EF5C4,Vacant=0x738596,Contract=0x15242E,Target=0xFFFFFF}
local hideout,unknown=0x944E8C34,0x84BA40CC
local looks={
Delivery={warehouse,0x15242E,colors.Crew,1.13},
Contract={warehouse,0x15242E,0xFFC94A,1.18},
Search={unknown,0x15242E,0xFFC94A,1.18},
Offer={unknown,0x15242E,0xFFFFFF,1.18},
Target={npcTarget,0xFFFFFF,0xD3303E,1.32},
War={unknown,0xFFFFFF,scarlet,1.25},
Planned={unknown,0xFFFFFF,scarlet,1.18},
Pinned={hideout,0x101526,0x52DEFF,1.03},
Crew={hideout,colors.Crew,0x15242E,1.0},
Home={hideout,colors.Crew,0x15242E,1.1},
Takeover={clock,colors[C.player],0x15242E,1.04},
Objectives={unknown,0x191928,0xFF913D,1.04},
Bodyguard={hideout,colors.Crew,0x15242E,1.0},
Aid={hideout,0xFFC94A,0x15242E,1.12},
Encounter={unknown,0x101926,0xFFFFFF,1.12}
}
local styles,sites,warnings={},{},{}
local cursor,live,tracked=0,nil,nil
local contract,searchArea,legacy,following,conflict,claim,zone
local function warn(key,why)
if not warnings[key]then log(why)warnings[key]=true end
end
local api=bridge.map or{}
local rows,sprites={},{}
local groups={Contract="Contracts",Search="Contracts",Offer="Contracts",Target="Contracts",Objectives="Contracts",Encounter="People",
Bodyguard="People",Aid="People",Delivery="Crew",
Takeover="Crew",Crew="Crew",Home="Crew",War="Disputes",Planned="Disputes",Pinned="Tracked"}
local function acquire(f,name,opts)
local ok,id=pcall(f,name,opts)
if ok and type(id)=="number" and id>0 then return id end
return false
end
local function category(id)
if not api.style_remove or not api.row_add or not api.row_remove then return nil end
if rows.root==nil then
rows.root=acquire(api.row_add,"territory",{label="Perpetuity"})
if not rows.root then warn("row","Perpetuity filter unavailable. Keeping normal map icons.")end
end
if not rows.root then return nil end
local name=groups[id]or(if id:sub(1,7)=="Leader_" then "People" else "Territory")
if rows[name]==nil then
rows[name]=acquire(api.row_add,"territory_"..name,{parent=rows.root,label=name})
end
return rows[name]or rows.root
end
local artworkSet=Emblems or require("./emblems")
local crests=table.clone(artworkSet.art)
local intel={}
local ivory=0xFFF6CE
for owner,tint in pairs(colors)do
if crests[owner]and owner~=C.player and owner~="Vacant" then
local role="Intel_"..owner
intel[owner]=role
crests[role]=crests[owner]
looks[role]={hideout,tint,ivory,1.21}
groups[role]="Intel"
end
end
local function rgba(c)
return string.char(bit32.rshift(c,16),bit32.extract(c,8,8),bit32.band(c,255),255)
end
local near=false
local delivery,retryLoad
local function stockParent(id)
if id=="Bodyguard" then return 0xFAAB68A9 end -- BLIP_STYLE_FRIENDLY
return if id~="Aid" and id~="Encounter" and crests[id]and id~="Planned" and id~="War" then property elseif near then(if id=="War" or id=="Planned" or id=="Target" then 0x63B83205 else property)else objective
end
local function artwork(id)
if(id=="Offer" or id=="Search")and m.portrait and api.sprite_add and api.sprite_remove and api.style_remove then
if sprites[id]~=nil then return sprites[id]or nil end
local rows={}
for i,s in ipairs(m.portrait)do
rows[i]=string.rep(string.char(math.round(s[4]*255),math.round(s[5]*255),math.round(s[6]*255),255),s[3]-s[1])
end
sprites[id]=acquire(api.sprite_add,"operation_"..id,{shape="circle",fit="cover",width=80,height=80,
rgba=table.concat(rows),rim=9,rim_color=looks[id][3],ground=0x15242E})
return sprites[id]or nil
end
local art=crests[id]
if not art or not api.style_remove or not api.sprite_add or not api.sprite_remove then return nil end
if sprites[id]~=nil then return sprites[id]or nil end
local pin=id:sub(1,6)=="Intel_"
local tint=if pin then looks[id][2]else colors[id]or colors.Crew
if id=="Aid" then tint=looks.Aid[2]end
if id=="Encounter" then tint=looks.Encounter[3]end
local ground,mark=tint,0x101926
if id=="Takeover" then ground,mark=0x15242E,tint end
if id=="Planned" or id=="War" then tint,ground,mark=scarlet,scarlet,0xFFFFFF end
local bg,fg=rgba(ground),rgba(mark)
local pixels=table.create(8)
if id=="War" then
pixels[1]=artworkSet.flags(bg,fg)
else
for y=1,8 do
local line=""
for x=7,0,-1 do
line..=string.rep(if bit32.extract(art[y+1],x)==1 then fg else bg,3)
end
pixels[y]=string.rep(line,3)
end
end
sprites[id]=acquire(api.sprite_add,"operation_"..id,{shape=if pin then "pin" else art[1],fit="inside",width=24,height=24,
rgba=table.concat(pixels),rim=if pin then 11 elseif id=="Takeover" then 10 else 4,
rim_color=if pin then ivory else tint,ground=ground})
if not sprites[id]then warn("glyph","Custom map icons unavailable. Using tinted stock symbols.")end
return sprites[id]or nil
end
local function style(id)
if styles[id]~=nil then return styles[id]end
if type(api.style_add)~="function" then return nil end
local spec=looks[id]
local name,group,icon="operation_"..id,category(id),artwork(id)
local stock=if spec then spec[1]else warehouse
local tint=if spec then spec[2]else colors[id]
local parent=stockParent(id)
local opts={category=group,parent=parent,sprite=icon or stock,
sprite_color=if icon then 0xFFFFFF else tint,frame_color=if spec then spec[3]else 0x15242E}
local function publish()
opts.category=group
local h=acquire(api.style_add,name,opts)
if not h and group then
opts.category=nil
h=acquire(api.style_add,name,opts)
end
return h
end
local h=publish()
if not h and icon then
opts.sprite,opts.sprite_color=stock,tint
h=publish()
end
if not h then
opts.category,opts.parent=nil,if parent==property then objective else property
h=acquire(api.style_add,name,opts)
end
if h then styles[id]=h return h end
warn("style","Custom plates unavailable.")
return nil
end
local function badge(id)
local h,s=style(id),looks[id]
if h then return{style=h,scale=s[4]}end
if id=="Bodyguard" or id=="Aid" then
return{style=0x19365607,color=if id=="Aid" then Nav.COLORS.YELLOW else 0xE5F3941E,scale=s[4]}
end
local color=if id=="Encounter" then(Nav.COLORS and Nav.COLORS.WHITE)or 0x41DD2EAF
elseif id:sub(1,6)=="Intel_" then Nav.COLORS.WHITE or Nav.COLORS.YELLOW
elseif id=="Planned" or id=="War" or id=="Target" then Nav.COLORS.RED
elseif crests[id]then 0xE5F3941E else Nav.COLORS.YELLOW -- COLOR_TEAL for property markers
return{style=stockParent(id),sprite=s[1],color=color,scale=s[4]}
end
function m.contact()return badge("Encounter")end
local function legacySite(w)
local j=w.job
if j and j.active and not j.hunt and w.bases[j.site]and not w.bases[j.site].vacantUntil then return j.site end
end
function m.kind(w,i,pin)
if legacySite(w)==i then return "Contract" end
if w.war and w.war.site==i then return "War" end
if w.plan and w.plan.site==i then return "Planned" end
local cl=w.claim and w.claim.site==i and w.claim
if w.bases[i].tasks or(cl and cl.tasks)then return "Objectives" end
if w.bases[i].vacantUntil or cl then return "Takeover" end
local b=w.bases[i]
if intel[b.owner]and b.head and not b.head.due and S and S.informed and S.informed(w,i)then return "Intel" end
return if pin==i then "Pinned" else "Operation"
end
local function query(native,sig,...)
local ok,result=pcall(vise.native.call,native,sig,...)
if ok then return result end
warn(native,native.." unavailable: "..tostring(result))
return nil
end
local function present(row)
if not row or not row.id then return false end
local ok,x,y=pcall(vise.native.call,"MAP::GET_BLIP_COORDS","i32->v3",row.id)
if ok and type(x)=="number" and type(y)=="number" then
return(x-row.x)^2+(y-row.y)^2<16
end
return query("MAP::DOES_BLIP_EXIST","i32->b",row.id)==true
end
local function player()
local id=query("PLAYER::GET_PLAYER_INDEX","->i32")
return if type(id)=="number" and id>=0 then id else 0
end
local function stored(row,index)
return query("MAP::_IS_STORED_ROUTE_TO_BLIP","i32,i32,b,b->b",index or player(),row.id,true,true)==true
end
local function selected(row)
return present(row)and stored(row)
end
local watch
local slot=2
local function releaseRoute()
if watch and watch.owned then tracker:stop_gps_route(slot)end
watch=nil
end
local function checkRoute(now,x,y)
if not watch or now<watch.at then return end
local row=watch.row
if not present(row)or(x and y and(x-row.x)^2+(y-row.y)^2<=35^2)then
releaseRoute()
return
end
local active=query("MAP::IS_WAYPOINT_ACTIVE","->b")
local same,original=false,false
if active then
local ok,a,b=pcall(vise.native.call,"MAP::_GET_WAYPOINT_COORDS","->v3")
same=ok and type(a)=="number" and type(b)=="number" and(a-row.x)^2+(b-row.y)^2<60^2
if watch.previous and ok and type(a)=="number" and type(b)=="number" then
original=(a-watch.previous[1])^2+(b-watch.previous[2])^2<4
end
end
if watch.owned then
if active and(if watch.previous then not original else not same)then releaseRoute()
elseif watch.blip then watch.at=now+.5
elseif watch.actor~=row.handle or(not row.handle and(row.x-watch.x)^2+(row.y-watch.y)^2>4)then
local stored=watch.stored
releaseRoute()
if active==false then watch={row=row,at=now+.5,stored=stored}end
else watch.at=now+.5 end
return
end
local found=query("PATH::GET_GPS_BLIP_ROUTE_FOUND","->b")
local onRoute=stored(row)
log("GPS check / "..row.title.." / stored="..tostring(onRoute).." / line="..tostring(found).." / waypoint="..tostring(active).." / matches="..tostring(same))
if found==false and(active==false or same)and(not watch.stored or onRoute)
and query("PATH::_HAS_ROUTE_IN_GPS_SLOT","i32->b",slot)==false
and query("PATH::_IS_PENDING_ROUTE_IN_GPS_SLOT","i32->b",slot)==false
and tracker:start_gps_route(slot,row.x,row.y,row.z,{entity=row.handle})then
watch.owned=true watch.at=now+.5
watch.actor,watch.x,watch.y=row.handle,row.x,row.y
log("Requested VISE route / "..row.title)
else watch=nil end
end
local fixed=if bridge.text_set and bridge.text_clear and vise.joaat then{}else nil
local function releaseCaption(row)
if row.key then
pcall(if row.fixed then bridge.text_clear else bridge.text_key_release,row.key)
row.fixed,row.key=nil,nil
end
end
local function remove(row)
if not row then return end
if following and following.row==row then
if selected(row)or(watch and watch.row==row and watch.owned)then following.row=nil else following=nil end
end
if watch and watch.row==row then releaseRoute()end
if row.id then tracker:remove_blip(row.id)end
releaseCaption(row)
end
local function caption(row,title,fallback,detail)
local function text(s)return if Locale then Locale.label(s)else s end
if fixed then
local n=row.index
if fixed[n]==nil then
local ok,key=pcall(vise.joaat,"perpetuity_map_site_"..n)
fixed[n]=ok and type(key)=="number" and key>0 and key or false
end
local key=fixed[n]
if key then
local ok,set=pcall(bridge.text_set,key,text(detail or title))
if ok and set==true then
if pcall(vise.native.call,"MAP::_BLIP_SET_TEXT_BY_HASH","i32,u32->",row.id,key)then
row.key,row.fixed,row.title,row.detail=key,true,title,detail
return true
end
pcall(bridge.text_clear,key)
if row.fixed then row.fixed,row.key=nil,nil end
end
fixed[n]=false
warn("text","Live map captions unavailable. Using shared labels and rounded timers.")
end
end
if type(bridge.text_key)=="function" and type(bridge.text_key_release)=="function" then
local ok,key,reason=pcall(bridge.text_key,text(title))
if ok and reason=="out_of_memory" then
warn("slots","VISE map text slots full. Check Operations for live timers until GTA restarts.")
if fallback then ok,key=pcall(bridge.text_key,text(fallback))end
end
if ok and type(key)=="number" and key~=0 then
local done=pcall(vise.native.call,"MAP::_BLIP_SET_TEXT_BY_HASH","i32,u32->",row.id,key)
if done then
releaseCaption(row)
row.key=key row.title=title row.detail=detail
return true
end
pcall(bridge.text_key_release,key)
end
end
warn("label","Map text unavailable. Check the VISE text bridge.")
return false
end
local function create(x,y,z,title,opts,fallback,index,detail)
local id=tracker:add_coord_blip(x,y,z,opts)
if not id then warn("marker","Map declined a marker: "..title)return nil end
local row={id=id,x=x,y=y,z=z,title=title,index=index}
caption(row,title,fallback,detail)
return row
end
function m.timing(w,i,kind)
if kind=="Takeover" then
local at=w.bases[i].vacantUntil
if not at then return "on exit" end
local minutes=math.ceil((at-w.world)/60)
if minutes<=0 then return "now" end
if minutes<60 then return "in "..minutes.."m" end
return string.format("in %dh %02dm",math.floor(minutes/60),minutes%60)
elseif kind=="Planned" then
return S.raidWait(w,true):lower()
elseif kind=="War" then
if w.war.arrival and w.war.arrival>w.t then return "incoming "..math.ceil(w.war.arrival-w.t).."s" end
local seconds=math.ceil(w.war.ends-w.t)
if seconds<=0 then return "Live" end
return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
return nil
end
local function clockTitle(w,i,kind)
if kind=="War" then
local left=w.war.ends-w.t
if left>180 then
return if w.bases[i].owner==C.player and left<=420 then "Turf war - within "..math.ceil(left/60).."m" else "Turf war"
end
return "Turf war - "..m.timing(w,i,kind)
end
if kind=="Planned" then return "Raid at "..S.raidTime(w)end
local at=w.bases[i].vacantUntil
if not at then return "Claim resolves on exit" end
if at-w.world<=3600 then return "Crew arrives "..m.timing(w,i,kind)end
local m15=math.ceil((at-w.world)/900)*15
if m15>1440 then return "Crew arrival pending" end
return string.format("Crew arrives within %dh %02dm",math.floor(m15/60),m15%60)
end
local arrivals={}
local focusX,focusY,focusPlayer,focusRoute
local hidden={}
local function site(w,i,highlight,refresh,gps)
local p,b=C.sites[i],w.bases[i]
if p.retired then return end
if known and not known(w,i)and not((gps or highlight)and w.options.showAllSites)then
remove(sites[i])sites[i]=nil arrivals[i]=nil hidden[i]=nil
return
end
local kind=m.kind(w,i,highlight and i)
local job=kind=="Contract"
local war,planned=kind=="War",kind=="Planned"
local officer=if kind=="Intel" then b.head.uid else nil
local show=w.options.sites or highlight or job or war or planned or officer~=nil or kind=="Objectives" or(w.claim~=nil and w.claim.site==i)
if S and S.enabled and not S.enabled(w,"sites")and not(job or highlight or gps)then
remove(sites[i])
sites[i]=nil arrivals[i]=nil hidden[i]=nil
return
end
local old=sites[i]
if focusX and show and not highlight and not gps and not(w.claim and w.claim.site==i)
and(kind=="Operation" or kind=="Intel" or kind=="Takeover")
and(p.x-focusX)^2+(p.y-focusY)^2>1609.344^2 then
if old and old.id then
if focusRoute==old or(watch and watch.row==old)then return end
focusPlayer=focusPlayer or player()
if stored(old,focusPlayer)and present(old)then focusRoute=old return end
end
remove(old)
sites[i]=nil
hidden[i]=true
return
end
hidden[i]=nil
local timed=war or planned or kind=="Takeover"
local deadline=if planned then w.plan.at elseif war then w.war.ends else nil
local tick
if deadline and fixed and fixed[i]~=false then
tick=if planned then math.ceil((deadline-(w.lastCalendar or w.world))/60)
else math.max(0,math.ceil(deadline-w.t))
end
if timed and not refresh and old and old.id and old.kind==kind and old.show==show
and old.due==b.vacantUntil and old.owner==b.owner and old.deadline==deadline and old.tick==tick then return end
local home=kind=="Operation" and w.hq==i and b.owner==C.player
local family=kind=="Operation" and show and C.groups[b.owner].label
if kind=="Operation" and old and old.kind==kind and old.show==show and old.owner==b.owner
and old.home==home and old.place==p.label and old.family==family
and(old.id or w.t<(old.retry or 0))then return end
local plain="Operation - "..p.label
local title=if timed then clockTitle(w,i,kind)elseif kind=="Objectives" then "Finish site objectives" else kind.." - "..p.label
local detail
if officer then
local name=if S.displayName then S.displayName(b.head)else b.head.name
detail=(if highlight then "Pinned lead" else "Intel").." - "..name.." / "..p.label.." / "..C.groups[b.owner].label
title=intelLabel(detail,plain)
elseif kind=="Operation" and show then
detail=(if home then "Home base - "..p.label else plain).." / "..family
title=ownerLabel(detail,plain)
elseif timed and show and fixed and fixed[i]~=false then
if planned then
local left=m.timing(w,i,kind):gsub("^in ","")
detail=title..(if left~="" then " ("..left..")" else "").." / "..p.label
elseif war then
detail="Turf war - "..m.timing(w,i,kind).." / "..p.label.." / "..C.groups[b.owner].label
else
detail=(if b.vacantUntil then "Crew arrives "..m.timing(w,i,kind)else title).." / "..p.label
end
elseif show and fixed then
detail=title.." / "..C.groups[b.owner].label
end
arrivals[i]=if show then b.vacantUntil else nil
if timed and old and old.id and old.kind==kind and old.show==show then
old.due=b.vacantUntil old.owner=b.owner
old.deadline,old.tick=deadline,tick
if old.title~=title or(old.fixed and old.detail~=detail)then caption(old,title,old.fallback or plain,detail)end
return
end
if old and old.owner==b.owner and old.kind==kind and old.officer==officer and old.show==show and old.home==home and w.t<(old.retry or math.huge)then
local changed=old.id and(old.title~=title or(old.fixed and old.detail~=detail))
if not changed or caption(old,title,plain,detail)then old.place,old.family=p.label,family end
if not job or not old.id or w.t<(old.check or 0)then return end
old.check=w.t+2
if present(old)then return end
end
remove(old)
local opts
if officer then
opts=badge(intel[b.owner])
elseif show and home then
opts=badge("Home")
elseif show and looks[kind]then
opts=badge(kind)
elseif show then
if b.owner==C.player then opts=badge("Crew")
else
local h=style(b.owner)
opts=if h then{style=h,scale=1}else{style=property,sprite=warehouse,scale=1}
end
end
local fallback=if old and old.kind=="Operation" and old.owner==b.owner then old.title else plain
local row=if opts then create(p.x,p.y,p.z,title,opts,fallback,i,detail)else nil
if not row then
row={title=title,retry=w.t+(if job then 2 else 15)}
if w.options.sites and not opts then row.retry=w.t+30 end
elseif highlight or job or planned or war or officer then
log("Map icon: "..title.." | labelled="..tostring(row.key~=nil))
end
row.officer=officer
row.place,row.family=p.label,family
row.deadline,row.tick=deadline,tick
row.show=show row.kind=kind row.due=b.vacantUntil row.owner=b.owner row.fallback=fallback row.home=home
sites[i]=row
end
local px,py
local function far(p,r)return near and px and(p.x-px)^2+(p.y-py)^2>(r+150)^2 end
local function ring(p,r,c)
local id=tracker:add_radius_blip(p.x,p.y,p.z,r,{style=0x4A60B7C0,color=c})
if id and near then query("MAP::BLIP_ADD_MODIFIER","i32,u32->b",id,0xB170E8AF)end
return id
end
local function showZone(w)
local battle=w and w.war and w.war.site
if battle and far(C.sites[battle],cfg.radius)then battle=nil end
if battle and known and not known(w,battle)then battle=nil end
if zone and zone.site~=battle then
if zone.id then tracker:remove_blip(zone.id)end
zone=nil
end
if battle and not zone then
local p=C.sites[battle]
zone={site=battle,id=ring(p,cfg.radius,Nav.COLORS.RED)}
if not zone.id then warn("area","No war radius on the map.")end
end
end
local function reposition(row,now,x,y,z)
if not row.id then return now<row.check end
if now>=(row.verify or 0)then
row.verify=now+2
if not present(row)then return false end
end
if(x-row.x)^2+(y-row.y)^2+(z-row.z)^2<=.16 then return true end
if not tracker:set_blip_coords(row.id,x,y,z)then
if now<row.check then return true end
local ok,bx,by=pcall(vise.native.call,"MAP::GET_BLIP_COORDS","i32->v3",row.id)
if not ok or type(bx)~="number" or type(by)~="number" or(x-bx)^2+(y-by)^2>=1 then return false end
row.check=now+1
end
row.x,row.y,row.z=x,y,z
return true
end
local function coords(x,y,z)
return type(x)=="number" and type(y)=="number" and type(z)=="number"
and math.abs(x)+math.abs(y)+math.abs(z)<math.huge
end
local advance
local function origin(w,a)
if not known or known(w,a.origin)then return C.sites[a.origin].label end
end
local function approachLabel(a,place)
return C.groups[a.attacker].label..(if place then " from "..place else "").." to "..C.sites[a.site].label
end
local function refreshAdvance(w)
local a=w.war
if advance.attack~=a then remove(advance)advance=nil return end
if not advance.fixed then return end
local from=origin(w,a)
if advance.from~=from and caption(advance,"Advance party","Turf war",approachLabel(a,from))then
advance.from=from
end
end
function m.approach(w,x,y,z)
local a=w and w.war
if advance and advance.attack~=a then remove(advance)advance=nil end
if not a or not coords(x,y,z)or not tracker.add_coord_blip or not tracker.set_blip_coords then return end
if advance and w.t<advance.next then return end
if advance and not reposition(advance,w.t,x,y,z)then remove(advance)advance=nil end
if not advance then
local from=origin(w,a)
advance=create(x,y,z,"Advance party",badge("War"),"Turf war",#C.sites+32,approachLabel(a,from))
if not advance then return end
advance.attack=a advance.from=from advance.check=w.t+1
else refreshAdvance(w)end
advance.next=w.t+.75
end
local mystery
function m.encounter(w,handle,x,y,z)
if mystery and mystery.handle~=handle then remove(mystery)mystery=nil end
if not handle or handle==0 or not coords(x,y,z)then return end
if not tracker.remove_blip or not(tracker.add_coord_blip or tracker.add_entity_blip)then return end
local now=w.t
if mystery and now<mystery.checkAt then return end
local native=vise.native and vise.native.call
local moving=native and tracker.set_blip_coords
if mystery and mystery.id then
if mystery.attached then
mystery.checkAt=now+2
if not native or query("MAP::DOES_BLIP_EXIST","i32->b",mystery.id)~=false then return end
mystery.x,mystery.y=x,y
if present(mystery)then return end
elseif moving then
mystery.checkAt=now+.2
if reposition(mystery,now,x,y,z)then return end
else
mystery.checkAt=now+1
if(x-mystery.x)^2+(y-mystery.y)^2+(z-mystery.z)^2<=.16 then return end
end
remove(mystery)
end
local opts=m.contact()
local id,attached
if moving and tracker.add_coord_blip then id=tracker:add_coord_blip(x,y,z,opts)end
if not id and tracker.add_entity_blip then
id=tracker:add_entity_blip(handle,opts)
attached=id and true
end
if not id and not moving and tracker.add_coord_blip then id=tracker:add_coord_blip(x,y,z,opts)end
local delay=if not id then 1 elseif attached then 2 elseif moving then .2 else 1
mystery={id=id,handle=handle,x=x,y=y,z=z,attached=attached,index=#C.sites+3,
check=now+1,verify=now+2,checkAt=now+delay}
if id and native then caption(mystery,"Nearby encounter")end
end
local funerals={}
function m.memorial(w,loss,spot,index)
index=index or 1
local funeral=funerals[index]
local family=loss and C.groups[loss.owner]
if not family or not spot or not coords(spot.x,spot.y,spot.z)
or not tracker.add_coord_blip or not tracker.remove_blip then
if funeral then remove(funeral)funerals[index]=nil end
return
end
local x,y,z=spot.x,spot.y,spot.z
if funeral then
if funeral.uid==loss.uid and funeral.x==x and funeral.y==y and funeral.z==z then
if w.t<funeral.checkAt then return end
funeral.checkAt=w.t+2
if present(funeral)then return end
end
remove(funeral)
end
local detail="Funeral / "..spot.label.." / "..family.label
if loss.name and#detail+#loss.name<=72 then detail..=" / "..loss.name end
funeral=create(x,y,z,intelLabel(detail,"Funeral"),m.contact(),"Funeral",#C.sites+3+index,detail)or{x=x,y=y,z=z}
funeral.uid,funeral.checkAt=loss.uid,w.t+2
funerals[index]=funeral
end
local tipped={}
function m.memorials(w)
local losses=w.losses
if not(losses and losses[1])and not next(funerals)then return end
table.clear(tipped)
if losses then
for _,loss in ipairs(losses)do
if loss.revealed and loss.owner then tipped[loss.owner]=true end
end
end
if not next(tipped)and not next(funerals)then return end
for index,owner in ipairs(C.rivals)do
if tipped[owner]then
local loss,place=S.memorial(w,owner,nil,nil,true)
m.memorial(w,loss,place,index)
elseif funerals[index]then m.memorial(w,nil,nil,index)end
end
end
local escorts={}
local function clearEscort(slot)
if escorts[slot]then remove(escorts[slot])escorts[slot]=nil end
end
function m.bodyguard(w,a,pos,slot)
slot=slot or 1
local escort=escorts[slot]
if not a or not a.h or a.missing or not a.identity then clearEscort(slot)return end
local uid,h=a.identity.uid,a.h
local other=3-slot
if escorts[other]and escorts[other].handle==h then clearEscort(other)end
local role=if a.needsAid or a.aidCheck then "Aid" else "Bodyguard"
if escort and(escort.handle~=h or escort.uid~=uid or escort.role~=role)then clearEscort(slot)escort=nil end
if escort and w.t<escort.checkAt then return end
if escort and escort.attached then
if w.t>=escort.verify then
escort.verify=w.t+2
if query("MAP::DOES_BLIP_EXIST","i32->b",escort.id)==false then
local x,y,z=pos(h)
if not coords(x,y,z)then return end
escort.x,escort.y=x,y
if not present(escort)then clearEscort(slot)escort=nil end
end
end
elseif escort then
local x,y,z=pos(h)
if not coords(x,y,z)then return end
if not reposition(escort,w.t,x,y,z)then clearEscort(slot)escort=nil end
end
local name=if S and S.displayName then S.displayName(a.identity)else a.identity.name
local fallback=if role=="Bodyguard" then "Bodyguard" elseif a.aidCheck then "Checking recovery"
elseif a.usedAid then "Down, aid used" else "Bodyguard down"
local detail=fallback.." - "..name
if role=="Aid" and not a.usedAid then detail..=" / Crew > Roster > First aid" end
local title=guardLabel(detail,fallback)
if not escort then
local opts=badge(role)
local index=#C.sites+(if slot==1 then 2 else 42)
local id=tracker.add_entity_blip and tracker:add_entity_blip(h,opts)
if id then
escort={id=id,attached=true,index=index,title=title}
caption(escort,title,fallback,detail)
else
local x,y,z=pos(h)
if coords(x,y,z)then escort=create(x,y,z,title,opts,fallback,index,detail)end
escort=escort or{}
end
escort.uid,escort.handle,escort.role=uid,h,role
escort.check=w.t+1 escort.verify=w.t+2
elseif escort.id and(escort.title~=title or(escort.fixed and escort.detail~=detail))then
caption(escort,title,fallback,detail)
end
escorts[slot]=escort
escort.checkAt=w.t+(if escort.id then .2 else 1)
end
local function activeHunt(w)
local j=w.job
if j and j.active and type(j.hunt)=="table" then return j,j.hunt end
end
local function huntKind(w,h)
return if h and(h.found or(w.options and w.options.easy==true))then "Target" else "Search"
end
local function radius(now,x,y,z,r)
local p={x=x,y=y,z=z}
if r and far(p,r)then r=nil end
local a=searchArea
if a and(not r or r~=a.radius or x~=a.x or y~=a.y or z~=a.z)then
remove(a)searchArea=nil a=nil
end
if not r or(a and now<a.verify)then return end
if a and a.id then
if present(a)or query("MAP::DOES_BLIP_EXIST","i32->b",a.id)==true then a.verify=now+2 return end
remove(a)
end
local id=ring(p,r,Nav.COLORS.YELLOW)
searchArea={id=id,x=x,y=y,z=z,radius=r,verify=now+2}
if not id then warn("search","No search radius on the map.")end
end
local function hunt(w,actor,x,y,z,paused)
local j,h=activeHunt(w)
local kind=huntKind(w,h)
local target=kind=="Target"
if following and(following.job~=w.job or not w.job.active)then following=nil end
if contract and(contract.job~=j or contract.uid~=j.uid or contract.kind~=kind)then
remove(contract)contract=nil
end
if not j then radius(w.t)return end
if live and(live.uid==j.uid or(actor and actor==live.handle))then m.clearLeader()end
if paused and contract and contract.handle then actor,x,y,z=contract.handle,contract.x,contract.y,contract.z end
if not target or not actor or not coords(x,y,z)then
actor=nil
if h.found and coords(h.lastX,h.lastY,h.lastZ)then x,y,z=h.lastX,h.lastY,h.lastZ
else x,y,z=h.x,h.y,h.z end
end
if not coords(x,y,z)then
remove(contract)contract=nil radius(w.t)return
end
local r
if not target then
r=if type(h.radius)=="number" and h.radius>0 and h.radius<math.huge then h.radius else 200
end
radius(w.t,x,y,z,r)
if contract and not reposition(contract,w.t,x,y,z)then remove(contract)contract=nil end
local approximate=target and not actor and not h.found
local source=if target and not approximate then(if S and S.displayName then S.displayName(j)else j.name)
else h.label
if contract and contract.source==source and contract.radius==r and contract.handle==actor and contract.approximate==approximate then return end
local plain=if approximate then "Target area" elseif target then "Contract target" else "Search area"
local detail=if approximate then plain.." - "..(source or "Contract")
elseif target then(if actor then "Target - " else "Last known - ")..(source or plain)
else plain.." - "..(source or "Contract").." / "..math.ceil(r).." m"
local title=if target and not approximate then personLabel(detail,plain)else searchLabel(detail,plain)
if not contract then
local opts=badge(kind)
contract=create(x,y,z,title,opts,plain,#C.sites+1,detail)or{title=title}
contract.job,contract.uid,contract.kind=j,j.uid,kind
contract.check,contract.verify=w.t+1,w.t+2
elseif contract.id and(contract.title~=title or(contract.fixed and contract.detail~=detail))then
caption(contract,title,plain,detail)
end
contract.source,contract.radius,contract.handle,contract.approximate=source,r,actor,approximate
end
local function restore(w,pin,full)
focusX,focusY,focusRoute=nil,nil,nil
if not next(hidden)then return end
local restored=0
for i in pairs(hidden)do
site(w,i,i==pin)
restored+=1
if not full and restored>=8 then break end
end
end
function m.refreshTimers(w,pin)
restore(w,pin,true)
if advance then refreshAdvance(w)end
showZone(w)
hunt(w,nil,nil,nil,nil,true)
for i,p in ipairs(C.sites)do
if p.retired or not w.bases[i]then continue end
local row=sites[i]
local kind=m.kind(w,i,pin)
if kind=="Intel" or kind=="War" or kind=="Planned" or
(row and(row.kind=="Intel" or row.kind=="War" or row.kind=="Planned" or
(row.id and row.kind==kind and kind=="Takeover")))then
site(w,i,i==pin,true)
end
end
end
local waiting,offerAt
function m.offer(w,enabled,x,y,quiet)
local j=w.job
local h=enabled and j and not j.active and j.hunt
if waiting and(not h or waiting.job~=j or(w.t>=waiting.verify and not present(waiting)))then
remove(waiting)waiting=nil offerAt=nil
end
if not h or not coords(h.x,h.y,h.z)or(offerAt and w.t<offerAt)then return end
if not waiting then
local detail="Job offer - "..j.name.." / $"..j.fee
waiting=create(h.x,h.y,h.z,searchLabel(detail,"Job offer"),badge("Offer"),"Job offer",#C.sites+41,detail)
if not waiting then offerAt=w.t+2 return end
waiting.job,waiting.verify,waiting.look=j,w.t+2,0
end
local verified=w.t>=waiting.verify
if verified then waiting.verify=w.t+2 end
if w.t<waiting.look then return end
waiting.look=w.t+.25
if not stored(waiting)or(not verified and not present(waiting))then
waiting.pickX=nil waiting.opened=nil return
end
if quiet then waiting.opened=true return end
if waiting.opened or not x or not y then return end
if not waiting.pickX then waiting.pickX,waiting.pickY=x,y return end
if(x-waiting.pickX)^2+(y-waiting.pickY)^2>=36 then
waiting.opened=true
return true
end
end
local function restyle()
near=not near
for _,r in pairs(funerals)do remove(r)end
table.clear(funerals)
m.approach()m.encounter(nil,nil)clearEscort(1)clearEscort(2)m.clearLeader()m.resetSites()showZone(nil)radius(0)
remove(contract)contract=nil
remove(waiting)waiting=nil offerAt=nil
remove(delivery)delivery=nil retryLoad=nil
for _,h in pairs(styles)do if h then pcall(api.style_remove,h)end end
table.clear(styles)
end
local function quiet(w)
if not near or w.t<(m.q or 0)then return end
m.q=w.t+.25
local a,b
if query("MAP::IS_WAYPOINT_ACTIVE","->b")then a,b=vise.native.call("MAP::_GET_WAYPOINT_COORDS","->v3")end
local function set(r,keep)
if not r or not r.id then return end
local far=not keep and r~=sites[tracked or 0]and not(watch and watch.row==r)and not(a and r.x and(r.x-a)^2+(r.y-b)^2<3600)
if far~=(r.q==true)then r.q=far query("MAP::BLIP_"..(if far then "ADD" else "REMOVE").."_MODIFIER","i32,u32->b",r.id,0x52521B55)end
end
set(contract)set(live)set(mystery)set(escorts[1])set(escorts[2])set(delivery)set(waiting)
for _,r in pairs(funerals)do set(r)end
for i,r in pairs(sites)do
if r.kind and r.kind~="Operation" and r.kind~="Intel" and stockParent(r.kind)~=property then set(r,r.kind=="War" and w.bases[i].owner==C.player)end
end
end
function m.update(w,pin,x,y,actor,tx,ty,tz,focus)
if(w.options.near==true)~=near then restyle()end
px,py=x,y
focusPlayer,focusRoute=nil,nil
if focus and x and y then
local started=not focusX
focusX,focusY=x,y
if started then
for i in pairs(sites)do site(w,i,i==pin)end
end
else restore(w,pin)end
hunt(w,actor,tx,ty,tz)
local active=legacySite(w)
if active and legacy~=active then style("Target")end
local battle=w.war and w.war.site
local hot=battle or(w.plan and w.plan.site)
local pending=w.claim and w.claim.site
showZone(w)
if legacy and legacy~=active then site(w,legacy,legacy==pin)end
if tracked and tracked~=pin then site(w,tracked,false)end
if conflict and conflict~=hot then site(w,conflict,conflict==pin)end
if claim and claim~=pending then site(w,claim,claim==pin)end
legacy,tracked,conflict,claim=active,pin,hot,pending
if active then site(w,active,active==pin)end
if pin and pin~=active then site(w,pin,true)end
if hot and hot~=pin then site(w,hot,false)end
if pending and pending~=pin then site(w,pending,false)end
for i,due in pairs(arrivals)do
if i~=pin and w.bases[i].vacantUntil~=due then site(w,i,false)end
end
for _=1,3 do
cursor=cursor%#C.sites+1
if cursor~=pin and cursor~=active and cursor~=hot and cursor~=pending
and(focusX or not hidden[cursor])then site(w,cursor,false)end
end
tracker:tick()
checkRoute(w.t,x,y)
pcall(quiet,w)
end
function m.resetSites(keep)
focusX,focusY,focusRoute=nil,nil,nil
table.clear(hidden)
for i,row in pairs(sites)do
if i~=keep then remove(row)sites[i]=nil arrivals[i]=nil end
end
cursor=0
tracked=nil
end
function m.clearLeader()
if live then remove(live)live=nil end
end
function m.hasActor(h)
return(live and live.id and live.handle==h)or(contract and contract.id and contract.handle==h)
end
function m.leader(w,handle,i,x,y,z)
if not handle or not z then m.clearLeader()return end
local b=w.bases[i]
local job=legacySite(w)==i and w.job.uid==b.head.uid
if(activeHunt(w)and w.job.uid==b.head.uid)or(contract and contract.handle==handle)then
m.clearLeader()return
end
if not job and b.owner~=C.player and S and S.located and not S.located(w,i)then
m.clearLeader()
return
end
local plain=if job then "Contract target" else "Leader"
local name=if S and S.displayName then S.displayName(b.head)else b.head.name
local detail=(if job then "Target" else "Leader").." - "..name.." / "..C.groups[b.owner].label
local title=personLabel(detail,plain)
if live and(live.handle~=handle or live.job~=job or live.uid~=b.head.uid or live.owner~=b.owner
or not reposition(live,w.t,x,y,z))then m.clearLeader()end
if live and live.id and(live.title~=title or(live.fixed and live.detail~=detail))then
caption(live,title,plain,detail)
end
if not live then
local role=if job then "Target" else "Leader_"..b.owner
if not looks[role]then looks[role]={hideout,colors[b.owner],0x15242E,.91}end
local opts=badge(role)
live=create(x,y,z,title,opts,plain,0,detail)or{title=title}
live.job=job
live.owner=b.owner
live.uid=b.head.uid live.handle=handle live.check=w.t+1
log("Nearby "..title.." | marker="..tostring(live.id).." | labelled="..tostring(live.key~=nil))
end
end
function m.destination(w)
local i=legacySite(w)
if i then
if w.claim and w.claim.site==i then return end
local e=w.event
if e and e.field and e.person==w.job.uid and live and live.uid==w.job.uid then return live,"Target" end
return sites[i],"Base"
end
local j,h=activeHunt(w)
if not j then return end
local kind=huntKind(w,h)
if contract and contract.job==j and contract.uid==j.uid and contract.kind==kind and contract.id then
return contract,kind
end
return nil,kind
end
local function route(row,kind,manual,now)
if not present(row)then return false,"Waiting for this icon. Try GPS again shortly." end
local active=query("MAP::IS_WAYPOINT_ACTIVE","->b")
if active~=false and not manual then return false end
if active~=true and active~=false then return false,"Could not verify the current waypoint." end
if active~=true and stored(row)and query("PATH::GET_GPS_BLIP_ROUTE_FOUND","->b")~=false then
if watch and watch.row~=row then releaseRoute()end
return true
end
local previous
if active then
local read,x,y,z=pcall(vise.native.call,"MAP::_GET_WAYPOINT_COORDS","->v3")
if read and type(x)=="number" and type(y)=="number" and type(z)=="number" and
math.abs(x)+math.abs(y)>0 and math.abs(x)+math.abs(y)+math.abs(z)<math.huge then
previous={x,y,z}
end
end
if active and vise.native.resolve and tracker.stop_gps_route then
local probe,hash=pcall(vise.native.resolve,"VISE::_START_GPS_ROUTE_TO_BLIP")
if probe and type(hash)=="string" and hash~="" then
if not previous then return false,"Could not verify your waypoint." end
releaseRoute()
if query("PATH::_HAS_ROUTE_IN_GPS_SLOT","i32->b",slot)==false
and query("PATH::_IS_PENDING_ROUTE_IN_GPS_SLOT","i32->b",slot)==false
and query("VISE::_START_GPS_ROUTE_TO_BLIP","i32,u32,u32,i32->i32",slot,0x0490DEB3,0,row.id)==1 then
watch={row=row,at=now+.5,owned=true,blip=true,previous=previous}
return true
end
return false,"GPS busy. Your current waypoint is unchanged."
end
end
if active and not tracker:clear_waypoint()then
log("Could not clear the current GPS destination.")
return false,"Could not replace the current route. Clear it on the map and try again."
end
releaseRoute()
local id=player()
local ok,result=pcall(vise.native.call,"MAP::_PLAYER_ADD_ROUTE_TO_BLIP","i32,i32->",id,row.id)
if not ok or result==false then
if previous and query("MAP::IS_WAYPOINT_ACTIVE","->b")==false then
pcall(vise.native.call,"HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",previous[1],previous[2],previous[3],0)
end
log("GPS icon request failed: "..tostring(result))
return false,"GPS unavailable. Select the named icon on the map."
end
watch={row=row,at=now+1.5,stored=selected(row)}
log("GPS requested for player "..id.." / "..kind.." icon "..row.id.." / "..row.title.." ("..row.x..", "..row.y..")")
return true
end
function m.shipment(w,requested,rt)
local p,stage
if S and S.runs then p,stage=S.runs.destination(w,rt)end
if delivery and(delivery.place~=p or delivery.stage~=stage or
w.t>=delivery.check and not present(delivery))then
remove(delivery)delivery=nil retryLoad=nil
end
if not p then retryLoad=nil return end
if not delivery and(not retryLoad or w.t>=retryLoad or requested)then
local label=stage.." / "..p.label
delivery=create(p.x,p.y,p.z,loadLabel(label,"Drug run"),badge("Delivery"),"Drug run",#C.sites+40,label)
retryLoad=w.t+3
if delivery then delivery.place,delivery.stage=p,stage end
end
if delivery and(not delivery.check or w.t>=delivery.check)then delivery.check=w.t+2 end
if requested and delivery and not following and not(watch and watch.row~=delivery)
and(query("PATH::GET_GPS_BLIP_ROUTE_FOUND","->b")==false or selected(delivery))then
route(delivery,"Drug run",false,w.t)
end
end
function m.siteGPS(w,i)
if not C.sites[i]or C.sites[i].retired then return false,"Operation unavailable." end
site(w,i,not w.options.sites or tracked==i or(known and not known(w,i)),nil,true)
local ok,why=route(sites[i],"Operation",true,w.t)
if ok then following=nil end
return ok,why
end
function m.automatic(w,job)
if not job or w.job~=job or not job.active or watch or following then return false end
local row,kind=m.destination(w)
if not row or not present(row)then return nil end
if query("PATH::GET_GPS_BLIP_ROUTE_FOUND","->b")~=false then return false end
if not route(row,kind,false,w.t)then return false end
following={job=job,row=row}
return true
end
function m.navigate(w,request)
if not request and not following then return end
local j=w.job
local i=legacySite(w)
if not activeHunt(w)and(not i or(w.claim and w.claim.site==i)or w.bases[i].head.uid~=j.uid)then
following=nil
return false,if w.job and w.job.active then "Waiting for a search area." else "Contract no longer active."
end
if request and j~=request then return false,"The contract changed." end
if following and following.job~=j then following=nil end
local row,kind=m.destination(w)
if not request then
if not following or following.row==row or not row or not row.id then return end
if following.row and not selected(following.row)then following=nil return end
end
local ok,why=route(row,kind,request,w.t)
following=nil
if not ok then return false,why end
following={job=j,row=row}
return true
end
local function drop(held,key,removeFn)
local id=held[key]
if id and removeFn then
local ok,done,why=pcall(removeFn,id)
if ok and(done or why=="not_found" or why=="game ui bridge changed")then held[key]=nil end
elseif not id then held[key]=nil end
end
function m.crewStyle()
local g=C.groups[C.player]
if not g or not g.hex or not g.crest then return end
local color=g.hex~=colors.Crew
if not color and crests.Crew==g.crest then return end
for i,row in pairs(sites)do
if(row.owner==C.player and row.kind=="Operation" and(color or not row.home))
or(color and row.kind=="Takeover")then
remove(row)sites[i]=nil
end
end
if color then
for i=1,2 do if escorts[i]and escorts[i].role=="Bodyguard" then clearEscort(i)end end
end
if color and live and live.owner==C.player and not live.job then m.clearLeader()end
colors.Crew,crests.Crew=g.hex,g.crest
for _,id in ipairs({"Crew","Home","Bodyguard","Takeover","Leader_Crew"})do
if not color and id~="Crew" then continue end
if looks[id]then looks[id][2]=g.hex end
drop(styles,id,api.style_remove)
if not styles[id]then drop(sprites,id,api.sprite_remove)end
end
end
function m.relabel()
local function update(row)
if row and row.id and row.title then caption(row,row.title,nil,row.detail)end
end
for _,row in pairs(sites)do update(row)end
for _,row in pairs(funerals)do update(row)end
update(escorts[1])update(escorts[2])update(contract)update(mystery)update(advance)update(live)
update(waiting)update(delivery)
end
function m.stop()
remove(waiting)waiting=nil offerAt=nil
remove(delivery)delivery=nil retryLoad=nil
m.approach()
m.encounter(nil,nil)
for _,row in pairs(funerals)do remove(row)end
table.clear(funerals)
clearEscort(1)clearEscort(2)
releaseRoute()
following=nil legacy=nil conflict=nil claim=nil
remove(contract)contract=nil
radius(0)
showZone(nil)
m.clearLeader()
m.resetSites()
tracker:cleanup()
for key in pairs(styles)do drop(styles,key,api.style_remove)end
if next(styles)==nil then
local children=false
for key in pairs(rows)do
if key~="root" then
drop(rows,key,api.row_remove)
if rows[key]then children=true end
end
end
if not children then drop(rows,"root",api.row_remove)end
for key in pairs(sprites)do drop(sprites,key,api.sprite_remove)end
end
if fixed then table.clear(fixed)end
end
return m
end
return mapMarkers
end)()

local LiveView=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local V={}
local function finite(n)
return type(n)=="number" and n==n and math.abs(n)<1e6
end
local function resolve(c,uid)
local r,w,P,S=c.rt,c.w,c.people,c.S
if not w or not r or not r.ready or r.hidden or r.blocked or r.waiting or r.stopped
or not P or P.campaign~=w or not r.me or not c.journal or c.journal.locked
or not c.journal.index[uid]then return end
local found,conflict
local function add(a,h)
if not a or not a.identity or a.identity.uid~=uid or a.down or a.unknown or a.killed
or a.hidden or a.lastState=="Dead" or a.identity.fallen or a.owner=="Animal" then return end
if not h or h~=a.h or h==r.me or(found and found.h~=h)then conflict=true return end
if P.identified[h]and P.identified[h]~=uid then conflict=true return end
found=a
end
if r.guard then
local person=S.crew.find(w,uid)
for i=1,2 do
local a=duty.at(r,i)
if a and person and person==a.identity then add(a,a.h)end
end
end
local s=r.scene
local b=s and w.bases[s.i]
if b and b.owner==s.owner and b.head.uid==s.uid and not b.vacantUntil and not s.handoff then
for _,a in ipairs(r.actors)do
if s.roster[a.h]==a and(a.role~="head" or(uid==s.uid and S.located(w,s.i)))then add(a,a.h)end
end
end
local v=r.visit
if v and((w.event and v.e==w.event)or(v.hunt and w.job and w.job.active and w.job.hunt))then
for _,a in ipairs(v.actors)do
if not a.huntLead or P.identified[a.h]==uid then add(a,a.h)end
end
end
if r.enc and w.event then
add(r.enc,r.enc.h)
add(r.enc.contact,r.enc.peer)
end
local function managed(h)
if(s and s.roster[h])or duty.byHandle(r,h)
or(r.enc and(r.enc.h==h or r.enc.peer==h))then return true end
if v then for _,a in ipairs(v.actors)do if a.h==h then return true end end end
if r.scouts then for _,a in ipairs(r.scouts.actors)do if a.h==h then return true end end end
return false
end
if P.transient and S.enabled(w,"ambient")then
for h,a in pairs(P.transient)do
if a.identity and a.identity.uid==uid and a.t and w.t>=a.t and w.t-a.t<=90
and not managed(h)then add(a,h)end
end
end
if not found or conflict then return end
local record=c.journal:lookup(uid)
if not record or record.uid~=uid or record.owner=="Animal" or record.status=="Dead" then return end
return found
end
function V.find(c,game,uid)
if type(uid)~="number" or uid<=0 or uid>=2^53 or uid%1~=0 or not game or not game.world_to_screen then return end
local a=resolve(c,uid)
if not a then return end
local h,r,call=a.h,c.rt,c.call
local expected=a.postModel or a.model or a.raidModel
if type(expected)~="string" or expected=="" or not c.exists(h)or not c.people.subject(h)
or c.dead(h)~=false then return end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if type(model)~="string" or model:upper()~=expected:upper()
or(a.model and(type(a.model)~="string" or model:upper()~=a.model:upper()))then return end
local x,y,z=c.pos(h)
if not(finite(x)and finite(y)and finite(z)and finite(r.x)and finite(r.y)and finite(r.z))then return end
local dist=math.sqrt((r.x-x)^2+(r.y-y)^2+(r.z-z)^2)
if dist>32 or call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",h)~=true
or call("ENTITY::IS_ENTITY_VISIBLE","h->b",h)~=true
or call("ENTITY::IS_ENTITY_OCCLUDED","h->b",h)==true
or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",r.me,h,true,false)~=true then return end
local function joint(tag)
local u,v,q=call("PED::GET_PED_BONE_COORDS","h,i32,v3->v3",h,tag,0,0,0)
if not(finite(u)and finite(v)and finite(q))or(u-x)^2+(v-y)^2+(q-z)^2>4
or u*u+v*v+q*q<.0001 then return end
local px,py=game.world_to_screen(u,v,q)
if finite(px)and finite(py)and px>=0 and px<=1 and py>=0 and py<=1 then return px,py end
end
local hx,hy=joint(0x34C53E77)
local px,py=joint(0x8133DE19)
if not hx or not px or py-hy<.018 or py-hy>.65 then return end
local height=math.max(.12,(py-hy)*1.48)
local width=math.max(.068,height*.45+math.abs(px-hx))
local left,top=(px+hx-width)/2,hy-height*.21
if left<0 or top<0 or left+width>1 or top+height>1 then return end
return{x=left,y=top,w=width,h=height,distance=dist}
end
return V
end)()

local Radio=(function()
local R={}
local key="PerpetuityBroadcast1"
local labels={
{"quiet","Quiet street reports"},
{"light","Poses and gunshot paths"}
}
local words={
en={"New letter","New reply","Open Perpetuity to read it.","Gang news","Turf war","Incoming raid","Advance party","One fewer attacker at "," are headed for "},
fr={"Nouvelle lettre","Nouvelle réponse","Ouvrez Perpetuity pour la lire.","Actu des gangs","Guerre de gangs","Attaque imminente","Avant-garde","Un assaillant de moins à "," se dirigent vers "},
de={"Neuer Brief","Neue Antwort","Öffne Perpetuity, um zu lesen.","Gang-News","Revierkampf","Überfall steht bevor","Vorhut","Ein Angreifer weniger bei "," sind unterwegs zu "},
pt={"Nova carta","Nova resposta","Abra o Perpetuity para ler.","Notícias das gangues","Guerra de território","Ataque chegando","Vanguarda","Um atacante a menos em "," estão indo para "},
es={"Nueva carta","Nueva respuesta","Abre Perpetuity para leerla.","Noticias de bandas","Guerra de bandas","Ataque inminente","Avanzadilla","Un atacante menos en "," se dirigen a "}
}
function R.open(vise,cfg,log)
local db=vise.storage
local m={words=words[cfg.alertLanguage]or words.en}
local l=m.words
local flags={}
local loaded=false
function m.start()
if loaded then return end
if not db or not db.get then return end
local ok,data=pcall(db.get,key)
if not ok or(data~=nil and type(data)~="table")then return end
flags=table.clone(data or{})
flags.phone=nil flags.wire=nil flags.portraits=nil
loaded=true
end
function m.sync(rt)
rt.lightReports=flags.light==true
rt.quiet=flags.quiet==true
rt.words=l
end
local help={
"Mute routine street and patrol reports.",
"Record poses and supported gunshot paths in People. Off keeps injury details only."
}
function m.rows(list,index)
for i,row in ipairs(labels)do
local enabled=if row[1]=="light" then flags.light~=true else flags[row[1]]==true
table.insert(list,index+i-1,{row[2],if enabled then "On" else "Off",help[i]})
end
end
function m.toggle(i,rt)
m.start()
if not loaded or not labels[i]then return false end
local prop=labels[i][1]
local updated=table.clone(flags)
updated[prop]=updated[prop]~=true
local ok,written=pcall(db.set,key,updated)
if not ok or written~=true then log("Could not save Perpetuity preferences.")return false end
flags=updated
m.sync(rt)
return true
end
function m.language(code)
l=words[code]or words.en
m.words=l
end
return m
end
return R
end)()

local PaperWall=(function()
local P={}
local black={.035,.03,.02}
local graphite={.34,.30,.26}
local preprint={.085,.073,.062}
local white={.96,.938,.912}
local scarlet={.78,.104,.036}
local bright={1,.347,.204}
local duration=.49
local function settle(stack,t)
if stack.flip and t-stack.flip>=duration then stack.previous=nil stack.flip=nil end
end

local function choices(v)
local list={}
if v.primary then
table.insert(list,v.primary)
if v.retrySpawn then table.insert(list,"Retry spawn")end
table.insert(list,v.secondary)
end
return list
end
local function occurrence(w,index)
return math.floor((w.dogSent-2*index)/100)
end
local function acknowledge(w,rt)
local m=rt.dogMotion
if m and m.impact and not m.recorded then
local state=w.dogStamps
if state and m.serial==occurrence(w,m.index)and state:sub(m.index,m.index)=="x" then
state=state:sub(1,m.index-1).."."..state:sub(m.index+1)
w.dogStamps=if state:find("x",1,true)then state else nil
rt.dirtyAt=w.t
end
m.recorded=true
end
end
function P.preview(v,ui,w)
local i=v.closing and v.row and tonumber(v.row.num)
v.awaitStamp=i and w and w.dogStamps and w.dogStamps:sub(i,i)=="x"
v.answers=choices(v)
v.answerIndex=math.clamp((ui.choice or 0)+1,1,math.max(1,#v.answers))
v.stack={index=ui.mail}
end
function P.view(v,ui,w,rt)
if not w then return end
acknowledge(w,rt)
local p=ui.pointer
if v.open and not v.tabs and v.news then
if p and not p.free then
p.focus=if v.newsAction then "news:person" elseif v.earlier then "news:earlier" else "news:"..ui.feed
end
end
if not v.open or v.tabs or not v.inbox then
rt.dogMotion=nil rt.paperStack=nil
return
end
local t=v.wallTime or 0
local stack=rt.paperStack
if not stack or stack.index~=ui.mail then
local old=stack and stack.sheet
stack={index=ui.mail}
if old and ui.flipAt and t-ui.flipAt<duration then
stack.previous=old stack.flip=t stack.direction=ui.flipDir or 1
end
rt.paperStack=stack
end
settle(stack,t)
v.stack=stack
local index=v.closing and v.row and tonumber(v.row.num)
local m=rt.dogMotion
if m and(m.index~=index or m.serial~=occurrence(w,index))then m=nil rt.dogMotion=nil end
if index and not m and w.dogStamps and w.dogStamps:sub(index,index)=="x" then
m={index=index,serial=occurrence(w,index),elapsed=0}
rt.dogMotion=m
end
v.stamp=m
v.answers=choices(v)
v.answerIndex=math.clamp((ui.choice or 0)+1,1,math.max(1,#v.answers))
if p and not p.free then
p.focus=if#v.answers>0 then "paper:action"..(v.answerIndex-1)
elseif ui.mail<v.total then "paper:next" elseif ui.mail>1 then "paper:prev" else nil
end
end

function P.input(ui,w,rt,dx,dy,enter)
local v=rt.view
if not v or ui.tabs or ui.newsLink or ui.inspect then return dx,dy,enter end
local p=ui.pointer
local free=p and p.free
local hot=if free then p.hover or "" else ""
local pressed=free and(p.click or enter)and dx==0 and dy==0
if ui.tab==6 and v.news then
local scroll=v.newsScroll
local rail=scroll and scroll.rail
if p and(p.start or not free or not rail)then p.newsGrab=nil end
local start=free and rail and p.start and math.abs(p.x-rail.x)<=22 and p.y>=rail.y-6 and p.y<=rail.y+rail.h+6
if free and rail and(p.newsGrab or start or(hot=="news:rail" and pressed))then
local offset=p.y-rail.thumb
local grab=p.newsGrab or(if offset>=0 and offset<=rail.size then offset else rail.size/2)
p.newsGrab=if p.grip then grab else nil
local pos=math.clamp((p.y-rail.y-grab)/(rail.h-rail.size),0,1)
local index=math.round(pos*rail.range)
if v.total==1 then scroll.line=index
elseif ui.feed~=index+1 then
ui.feed=index+1
ui.newsFromEnd=nil ui.newsAction=nil ui.returnStory=nil
end
ui.changed=true
return 0,0,false
end
if p and dy==0 and not enter and p.wheel and p.wheel~=0 then
local n=p.newsWheel or 0
if n*p.wheel<0 then n=0 end
n+=p.wheel
if math.abs(n)>=.99 then
dy=-math.sign(n)
n-=math.sign(n)
ui.changed=true
end
p.newsWheel=math.clamp(n,-1,1)
elseif p then p.newsWheel=nil end
if pressed then
if hot=="news:earlier" and v.earlier then ui.newsAction=false return 0,0,true end
if hot=="news:person" and v.linkedStory then ui.newsAction=true return 0,0,true end
local target=tonumber(hot:match("^news:(%d+)$"))
if target and target>=1 and target<=v.total then return 0,target-ui.feed,false end
if hot=="news:up" then dy=-1
elseif hot=="news:down" then dy=1
else return 0,0,false end
enter=false
end
if scroll and dy~=0 and(scroll.max or 0)>0 then
local nextLine=math.clamp(scroll.line+dy*3,0,scroll.max)
if nextLine~=scroll.line then
scroll.line=nextLine
return 0,0,false
end
end
return dx,dy,enter
end
if ui.tab~=1 or not v.inbox then return dx,dy,enter end
acknowledge(w,rt)
local pick=tonumber(hot:match("^paper:action(%d+)$"))
if pressed and(hot=="paper:prev" or hot=="paper:next")then
return 0,if hot=="paper:prev" then -1 else 1,false
end
if dy~=0 then return 0,dy,false end
local items=v.answers or choices(v)
if#items==0 then return 0,0,false end
if pressed then
if not pick or pick>=#items then return 0,0,false end
if ui.choice~=pick then ui.cancel=nil end
ui.choice=pick enter=true
elseif dx~=0 then
ui.choice=math.clamp(ui.choice+dx,0,#items-1)ui.cancel=nil
return 0,0,false
end
if enter then
if v.stack and v.stack.previous then return 0,0,false end
if not v.primary or ui.choice>=#items then return 0,0,false end
end
return 0,0,enter
end

local function john(v,rect,dot,line,image)
local ox,oy,u=6,257,295/1254
local function part(x,a,b,c,dy)
return image("john",ox,oy+dy*u,295,295,1,nil,
ox+x*u,oy+(a+dy)*u,ox+b*u,oy+(c+dy)*u)
end
if not part(0,0,1254,510,0)then return end
local m=v.stamp
local t=v.wallTime or 0
if m and not v.inTransit and not(v.stack and v.stack.previous)then
local dt=if m.last then t-m.last else 0
m.last=t
if dt>=0 and dt<.18 then m.elapsed+=math.min(dt,.065)end
end
local s=if m then m.elapsed else 0
local y=-119
if s<.21 then y-=57*math.sin(s/.21*math.pi*.5)
elseif s<.355 then y=-176+176*((s-.21)/.145)^2
elseif s<.49 then y=0
elseif s<.86 then y=-119*math.sin((s-.49)/.37*math.pi*.5)end
part(0,510,190,1254,0)
part(470,510,1254,763,0)
part(581,763,1254,1254,0)
rect(ox+182*u,oy+758*u,402*u,165*u,{.02,.02,.02})
rect(ox+183*u,oy+923*u,402*u,178*u,white)
line(ox+186*u,oy+956*u,ox+445*u,oy+1075*u,black,1.7)
line(ox+445*u,oy+1075*u,ox+587*u,oy+993*u,black,1.7)
if s>=.355 then
part(196,961,584,math.min(1254,975+(s-.355)*731),0)
m.impact=true
end
part(174,510,470,763,y)
part(184,763,580,990,y)
end

local function copy(v,translate)
local paragraphs={}
local function add(s,space,kind,right)
if s and s~="" then
table.insert(paragraphs,{text=s,before=space or 1,kind=kind,align=if right then 1 else nil})
end
end
local function letter(body,aside)
if not body then return end
for i=1,3 do
if body[i]then add(translate(body[i]),if i==1 then 1.65 else 1)end
end
if aside then add(translate(aside))end
if not body[4]then return end
local endText=translate(body[4])
local closing,signature
if not body.outgoing and not body[4]:find("\n",1,true)and body[4]:match(",%s+[^,%.]+$")then
closing,signature=endText:match("^(.*,)%s+([^,]+)$")
end
if closing then
add(closing,1.18)
add(signature,0,"signature")
else
add(endText,1.18,nil,body.outgoing)
end
end
letter(v.opening,v.aside)
local function note(text,space)
if text then add(translate(text),space or .42,"note")end
end
local j=v.contract
if v.enclosure then note(v.enclosure,1.85)
elseif j then note(j.name..". "..j.site..". "..j.group..".",1.85)
elseif v.place and v.row then note(v.row.name..". "..v.place..".",1.85)end
if j and not v.closing then
local term=translate("Base fee").."  "..j.base
for _,extra in ipairs(j.extras or{})do term..="    "..translate(extra)end
add(term,.69,"note")
if j.tier then add(translate("Target intel").."    "..(j.tier+1)..translate("x health, improved aim, protection and stamina"),.42,"note")end
note(j.memory)
end
if v.closing then
letter(v.closing)
if v.amount then add("$"..v.amount.." "..translate("earned").."    "..(v.count or 0).." "..translate("of 2 bonuses"),1.35,"note")end
end
if not v.opening then note(v.nextJob or "Inbox")note(v.empty or v.jobHint)note(v.record)end
return paragraphs
end
local function arrange(paragraphs,width,face,maxY,baked)
for _,p in ipairs(paragraphs)do
local units=baked and face(60,if p.kind=="note" then 5 else 4)
local words={}
local offset=0
for spaces,word in p.text:gmatch("(%s*)(%S+)")do
local i=#words
offset+=#spaces
words[i+1],words[i+2]=offset+1,offset+#word
words[i+3]=if spaces:find("\n",1,true)then false elseif units then width(spaces,units,true)else spaces
words[i+4]=if units then width(word,units,true)else word
offset+=#word
end
p.words=words
end
for _,size in ipairs({28,24,21,18})do
local cap=if size>=24 then 882 elseif size==21 then 922 else 960
local rows={}
local units,breaks=0,0
for _,p in ipairs(paragraphs)do
local px=if p.kind=="note" then(if size==28 then 24 elseif size==24 then 21 else size)
elseif p.kind=="signature" then math.min(28,size+3)else size
local f=face(px,if p.kind=="note" then 5 else 4)
local start,stop,advance=nil,nil,0
local gap=if#rows==0 then 0 else p.before
local function emit()
if not start then return end
table.insert(rows,{p.text:sub(start,stop),0,p.align,gap,font=f,px=px})
breaks+=gap
units+=px
gap=0
end
local words=p.words
for i=1,#words,4 do
local space,word=words[i+2],words[i+3]
local w=if baked then word*px/60 else width(word,f,true)
local gapWidth=if not start or not space then 0 elseif baked then space*px/60 else width(space,f,true)
if start and(not space or advance+gapWidth+w>cap-4)then
emit()start=nil
end
if not start then start=words[i]advance=w
else advance+=gapWidth+w end
stop=words[i+1]
end
emit()
end
local step=math.min(1.37,(maxY-breaks*size*.68)/math.max(1,units))
if step>=1.23 or size==18 then
local gap=math.min(size*1.05,(maxY-units*step)/math.max(1,breaks))
local y=0
for _,row in ipairs(rows)do
y+=row[4]*gap
row.y=y
y+=row.px*step
end
return{rows=rows,cap=cap,leading=step*size,gap=gap,used=y,font=face(size,4)}
end
end
end

local function prompt(v)
if v.answer then return v.answer.title,v.answer.body end
if not v.opening then return v.ledger end
if v.closing then return v.pending or v.assessment,v.nextJob end
return v.jobHint,v.nextJob
end
local function getSheet(v,face,width,translate,scale,baked)
local paragraphs=copy(v,translate)
local memo={}
for i,p in ipairs(paragraphs)do memo[i]=(p.kind or "")..p.text end
local cache=table.concat(memo,"\n")
local q=v.scroll or{}
local t=q.layout
local status=v.row and v.row.status
local live=status=="Active" or v.primary and v.primary~="Accept"
local first,second=prompt(v)
local height=(if v.opening then 683 else 742)-80-(if first or second then 69 else 0)
local measure=width("Mission",face(24,5),true)
if not t or t.measure~=measure or t.cache~=cache or t.height~=height or t.fontKey~=face(24,4)or t.scale~=scale then
t=arrange(paragraphs,width,face,height,baked)
t.measure=measure t.fontKey=face(24,4)t.cache=cache t.scale=scale t.height=height
q.layout=t
end
local sheet={layout=t,note=first,detail=second,answers=v.answers or choices(v),selected=v.answerIndex or 1,
fields=v.opening~=nil,live=live,accepted=live or v.closing~=nil or status=="Abandoned",
declined=status=="Passed",closed=v.closing~=nil,stamp=v.stamp,pendingInk=v.awaitStamp}
return sheet
end
P.typeset=getSheet
local function drawing(v,rect,dot,line,label,face,paragraph,width,image,translate,scale,left,top,zoom)
image("tag0",11,27,274,132,1)
local stack=v.stack or{}
local time=v.wallTime or 0
settle(stack,time)
john(v,rect,dot,line,image)
local hover=v.pointer and v.pointer.free and v.pointer.hover
local function chevron(y,d,id)
local c=if hover==id then white else bright
for _,i in ipairs({0,8})do
line(245,y-d*i,262,y+d*(13-i),c,4)
line(262,y+d*(13-i),279,y-d*i,c,4)
end
if v.hit then v.hit(id,229,y-27,69,54)end
end
if(stack.index or 1)>1 then chevron(202,-1,"paper:prev")end
if(stack.index or 1)<(v.total or 0)then chevron(651,1,"paper:next")end
local sheet=v.typeset or getSheet(v,face,width,translate,scale)
stack.sheet=sheet
local ink=zoom and P.ink
if ink then ink.request(sheet.layout)end
local function printPage(page,dx,dy,interactive)
local paper=image("paper",310+dx,19+dy,1120,784,1)
local pen=if paper then black else white
local t=page.layout
local x=870-t.cap/2+dx
local y=80+dy
if x>=0 then
if not(paper and ink and ink.show(t,left+(870+dx)*zoom,top+y*zoom,zoom))then
for _,r in ipairs(t.rows)do
label(r[1],x,y+r.y,t.cap,pen,r.font,r[3],true)
end
end
local lower=if page.fields then 683 else 742
y+=t.used+math.clamp((lower-80-t.used-52)*.55,12,45)
if page.note then y=paragraph(page.note,x,y,t.cap,pen,face(21,5),26,if page.detail then 1 else 2)end
if page.detail then paragraph(page.detail,x,y+3,t.cap,pen,face(21,5),26,1)end
end
if not page.fields then return end
local f=face(28,4)
local by=727+dy
for i,key in ipairs({"Accept","Decline","Complete"})do
local title=translate(key)
local start=402+dx+(i-1)*313
local right=start+286
local colon=start+width(title,f,true)+6
if start<0 then continue end
local id="paper:action"..(i-1)
local offer=interactive and not page.live and page.answers[i]==key
local chosen=offer and(if v.pointer and v.pointer.free then hover==id else page.selected==i)
if offer and v.hit then v.hit(id,start-5,by-43,300,65)end
local field=if i==3 and paper then graphite else pen
label(title,start,by-25,206,if i==3 and paper then preprint else pen,f,0,true)
dot(colon,by-13,1.7,field)dot(colon,by-4,1.7,field)
line(colon+11,by,right,by-1,if chosen then scarlet else field,if chosen then 4.5 else 1.65)
local x=(colon+11+right)*.5
local y=by-12
if(i==1 and page.accepted)or(i==2 and page.declined)then
line(x-15,y-16,x+13,y+10,scarlet,5.1)
line(x+13,y+10,x+18,y+13,scarlet,2)
line(x+18,y-20,x-13,y+14,scarlet,5.5)
line(x-13,y+14,x-17,y+17,scarlet,2)
elseif i==3 and page.closed and not page.pendingInk and(not page.stamp or page.stamp.impact)then
if not(ink and ink.seal and ink.seal(left+x*zoom,top+y*zoom,zoom))then
for _,r in ipairs({22,27})do
for j=1,36 do
if j==9 or(j==23 and r==27)then continue end
local a,b=(j-1)*math.pi/18,j*math.pi/18
line(x+r*math.cos(a),y+r*math.sin(a),x+r*math.cos(b),y+r*math.sin(b),
scarlet,if r==27 then 3 else 1.5,.65+.09*(j%4))
end
end
end
line(x-12,y-1,x-3,y+9,scarlet,5)
line(x-3,y+9,x+14,y-13,scarlet,5)
end
end
if interactive and page.live then
for i,title in ipairs(page.answers)do
local id="paper:action"..(i-1)
local y=577+(i-1)*60
if v.hit then v.hit(id,9,y-7,211,50)end
local active=if hover then hover==id else i==page.selected
label(title,9,y,211,if active then bright else white,face(23,3),.5)
end
end
end
local bottomTint,topTint={.52,.46,.37},{.75,.68,.57}
if image("paper",294,27,1124,791,.88,bottomTint,294,27,332,771)then
image("paper",294,27,1124,791,.88,bottomTint,294,771,1418,818)
else image("paper",294,27,1124,791,.88,bottomTint)end
if image("paper",320,6,1112,803,.98,topTint,320,6,1432,51)then
image("paper",320,6,1112,803,.98,topTint,1386,51,1432,779)
image("paper",320,6,1112,803,.98,topTint,320,779,1432,809)
else image("paper",320,6,1112,803,.98,topTint)end
local backTint={.88,.83,.74}
if image("paper",298,16,1122,793,1,backTint,298,16,1420,54)then
image("paper",298,16,1122,793,1,backTint,298,54,345,768)
image("paper",298,16,1122,793,1,backTint,1395,54,1420,768)
image("paper",298,16,1122,793,1,backTint,298,768,1420,809)
else image("paper",298,16,1122,793,1,backTint)end
if stack.previous and stack.flip and time-stack.flip<duration then
local down=stack.direction>0
local u=math.clamp((time-stack.flip)/duration,0,1)
local p=if down then u else 1-u
local away=math.sin(math.pi*p)^2
local dx=-1107*away
local dy=47*math.sin(2*math.pi*p)-30*away
local moving=if down then stack.previous else sheet
local rest=if down then sheet else stack.previous
if p<.5 then
image("paper",310,19,1120,784,1)
if ink then ink.show(rest.layout,left+870*zoom,top+80*zoom,zoom)end
printPage(moving,dx,dy,false)
else
image("paper",310+dx,19+dy,1120,784,1)
if ink then ink.show(moving.layout,left+(870+dx)*zoom,top+(80+dy)*zoom,zoom)end
printPage(rest,0,0,false)
end
else printPage(sheet,0,0,true)end
end

function P.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,control,translate,scale,broadcast,left,top,zoom)
if not v.open or v.tabs or not(v.inbox or v.news)then return false end
local pad=v.buttons
local back=if pad then pad.back else "Backspace"
local confirm=if pad then pad.accept else "Enter"
control(76,850,249,back,v.back or "Wall",bright,0)
if(v.total or 0)>1 then
control(344,850,366,"Up / Down",if v.inbox then "Contracts" else "Story",bright,0)
end
local buttons=v.answers or{}
if#buttons>1 or(v.earlier and v.linkedStory)then
control(715,850,359,"Left / Right","Choose",bright,0)
end
if#buttons>0 or(v.news and v.primary)then
control(1076,850,286,confirm,if v.news then v.primary else "Select",bright,1)
end
if v.news then
broadcast(v,rect,dot,line,label,face,paragraph,width,image,translate)
else
drawing(v,rect,dot,line,label,face,paragraph,width,image,translate or function(s)return s end,scale,left,top,zoom)
end
return true
end
return P
end)()

local function display(personnel,components,content)
local modules=personnel.modules
local Notices,Team=personnel.notices,content.team

local Portrait=(function()
local P={}
local W,H=192,240
local fields={"paper","skin","light","shadow","hair","shirt"}
local function valid(d,owner,generation,uid)
if type(d)~="table" or d.schema~=1 or d.verified~=true or d.owner~=owner
or d.generation~=generation or d.uid~=uid or type(uid)~="number"
or type(d.revision)~="number" or not(d.revision>=0 and d.revision%1==0)
or(d.cut~="short" and d.cut~="long" and d.cut~="crop")
or type(d.beard)~="boolean" then return false end
for _,key in ipairs(fields)do
local c=d[key]
if type(c)~="number" or c%1~=0 or c<0 or c>0xffffff then return false end
end
return true
end
local function rgba(n)
return 0xff000000+bit32.lshift(n%256,16)+bit32.band(n,0xff00)+bit32.rshift(n,16)
end
local function paint(buf,d)
local paper,skin,light,shade,hair,shirt=rgba(d.paper),rgba(d.skin),rgba(d.light),rgba(d.shadow),rgba(d.hair),rgba(d.shirt)
local ink=rgba(0x19242a)
local function run(y,a,b,c)
local x=math.max(0,math.floor(a+.5))
local n=math.min(W,math.floor(b+.5))-x
if n<=0 then return end
local offset=(y*W+x)*4
buffer.writeu32(buf,offset,c)
local count=1
while count<n do
buffer.copy(buf,offset+4*count,buf,offset,4*math.min(count,n-count))
count*=2
end
end
local cuts={}
local function polygon(c,p)
local lo,hi=H,0
for k=2,#p,2 do lo=math.min(lo,p[k])hi=math.max(hi,p[k])end
for y=math.max(0,lo),math.min(H,hi)-1 do
table.clear(cuts)
local j=#p
for k=2,#p,2 do
local a,b=p[j],p[k]
if(a>y)~=(b>y)then
table.insert(cuts,p[j-1]+(p[k-1]-p[j-1])*(y-a)/(b-a))
end
j=k
end
table.sort(cuts)
for k=1,#cuts,2 do run(y,cuts[k],cuts[k+1],c)end
end
end
for y=0,H-1 do
run(y,0,W,paper)
if y>=18 and y<=182 then
local dx=math.sqrt(82^2-(y-100)^2)
run(y,107-dx,107+dx,rgba(0xffdfa0))
end
end
polygon(ink,{-22,250,5,204,54,181,67,155,119,155,132,175,180,199,204,249})
if d.cut=="long" then polygon(hair,{30,185,35,59,63,27,107,21,143,36,156,71,170,198})end
polygon(skin,{63,118,62,174,100,219,127,176,117,115})
polygon(shade,{63,119,62,172,102,207,91,180,117,157,120,127})
polygon(skin,{50,88,38,80,42,114,55,123,65,146,96,171,118,165,140,136,146,81,127,46,78,40,48,60})
polygon(light,{92,61,126,50,143,72,141,88,122,84,111,93,107,84,76,83})
polygon(light,{115,96,127,117,117,121,112,118})
polygon(light,{124,109,142,99,137,124,130,131,123,119})
polygon(light,{76,101,108,103,106,114,90,121})
polygon(light,{93,143,125,141,117,158,103,159})
polygon(shade,{55,67,88,49,71,81,64,100,76,121,71,139,93,160,65,145,51,110,42,94,51,98})
polygon(shade,{81,92,111,95,105,107,91,104})
polygon(shade,{121,93,142,92,133,103,123,102})
polygon(shade,{112,93,108,117,101,121,111,126,122,122,111,118})
if d.cut=="short" then
polygon(hair,{47,96,34,47,45,43,46,34,56,34,60,25,68,28,79,17,87,21,100,14,107,19,121,16,125,23,137,25,139,31,149,33,148,41,156,46,143,80,134,60,83,60,67,76,61,99,56,85})
elseif d.cut=="long" then
polygon(hair,{45,85,38,44,68,21,126,21,154,80,120,44,99,64,59,76,58,102})
else
polygon(hair,{44,83,39,50,56,36,81,25,111,25,140,37,146,73,130,53,77,62,66,57,61,79,55,93})
end
polygon(hair,{74,86,94,84,107,90,104,94,86,90,73,92})
polygon(hair,{119,90,133,85,144,88,141,92,130,90,121,94})
polygon(ink,{80,98,93,94,103,99,94,97,84,100})
polygon(ink,{121,99,133,94,140,98,131,97})
for y=96,101 do run(y,92,98,ink)run(y,129,135,ink)end
polygon(ink,{92,136,106,132,112,133,118,131,128,135,113,136})
polygon(shade,{102,142,120,140,114,144})
if d.beard then
polygon(hair,{58,106,74,131,90,145,104,151,120,148,139,128,137,144,120,168,97,173,69,154,58,132})
polygon(hair,{87,134,100,125,114,127,121,125,130,132,109,130})
end
polygon(shirt,{-8,236,17,204,55,184,91,240})
polygon(shirt,{120,240,136,182,173,205,196,243})
polygon(paper,{61,165,99,215,80,202,62,210,49,182})
polygon(paper,{123,163,107,212,125,197,138,206,136,179})
end

function P.new(ui)
local canvas,pixels,owner,generation,uid,revision,due,ready
local session={}
function session.close()
if canvas then pcall(ui.canvas_destroy,canvas)end
canvas,pixels,owner,generation,uid,revision,due,ready=nil,nil,nil,nil,nil,nil,nil,nil
end
function session.tick(now,campaign,load,id,d)
if not campaign or not load or not valid(d,campaign,load,id)
or not(ui.canvas_create and ui.canvas_update and ui.canvas_draw and ui.canvas_destroy)then
if uid then session.close()end
return
end
if owner~=campaign or generation~=load then session.close()end
if uid~=id or revision~=d.revision then
owner,generation,uid,revision=campaign,load,id,d.revision
ready,due=false,now+120
end
if not due or now<due then return end
due=nil
local ok,value=pcall(function()
if not canvas then
local handle=ui.canvas_create(W,H)
if type(handle)~="number" or handle<=0 then return false end
canvas=handle
end
pixels=pixels or buffer.create(W*H*4)
paint(pixels,d)
return ui.canvas_update(canvas,pixels)
end)
ready=ok and value==true
end
function session.draw(d,x,y,w,h)
if not ready or not valid(d,owner,generation,uid)or d.revision~=revision then return false end
local ok,shown=pcall(ui.canvas_draw,canvas,x,y,w,h)
if not ok or not shown then ready=false end
return ready
end
return session
end
return P
end)()

local Lineup=(function()
return function(v,image,dot,line,label,face,width,control,colors,acid,white,muted,rect,paragraph,angle,portrait,questioning,stroke,ox,oy,k)
local p=v.people[v.selected]
local q=v.find
local col=q and q.col
local function tap(id,x,y,w,h)
if v.hit then v.hit(id,x,y,w,h)end
return v.pointer and v.pointer.hover==id
end
local function head(s,x,y,w,c,n)
local f=face(n,3)
local span=width(s,f,true)
if span>w then
f=face(math.max(26,math.floor(n*w/span)),3)
if width(s,f,true)>w then f=face(25,2)end
end
label(s,x,y,w,c,f,nil,p and s==p.name or false)
end
local function family(owner)
local c=colors[owner]
if not c then return white end
local l=c[1]*.21+c[2]*.72+c[3]*.07
if l>=.55 then return c end
local lift=(.55-l)/(1-l)
return{c[1]+(1-c[1])*lift,c[2]+(1-c[2])*lift,c[3]+(1-c[3])*lift}
end
if not image("tag3",19,8,249,106,1,acid)then head("People",31,39,249,acid,43)end
if q then
local hot=tap("filters",278,28,175,74)
label("Filters",280,44,171,if hot or col or v.onFilter or q.active then acid else white,face(31,3),.5)
if q.active or col then line(312,88,424,81,acid,4)end
end
if v.linkedHeadline then
paragraph(v.linkedHeadline,54,196,363,white,face(27,true),35,5)
else
if col then
local names={"Category","Sort by","Family","Rank"}
for i=0,if q.enabled then 3 else 1 do
local y=147+i*42
local tone=if col==i then acid else white
label(names[i+1],41,y,110,tone,face(22,2))
local s=if i==0 then({"All","Gang members","Civilians","Animals","Dead","Rivals"})[v.filter]else q.labels[i]
for k,side in ipairs({"-","+"})do
local x=if k==1 then 144 else 392
local hot=tap("filter:"..i..":"..side,x,y-6,42,40)
label(if k==1 then "<" else ">",x,y-4,42,if hot then white else acid,face(24,3),.5)
end
local font=if width(s,face(19))<=207 then face(19)else face(19,2)
label(s,186,y+1,206,if i==2 and q.color then family(q.color)else tone,font,.5)
end
end
local list=v.list or{y=148,step=42}
for i,row in ipairs(v.people)do
local y=list.y+(i-1)*list.step
local hot=tap("person:"..(v.first+i-1),34,y-5,357,list.step-1)
local selected=i==v.selected
local f=face(25,true)
if width(row.name,f,true)>332 then f=face(24,2)end
label(row.name,56,y,332,family(row.owner),f,0,true)
if selected or hot then
local c=if selected then acid else white
line(35,y+9,45,y+15,c,3)
line(45,y+15,33,y+20,c,3)
if selected then image("swipe",54,y+27,math.min(339,width(row.name,f,true)+8),5,.95,c)end
end
end
if list.thumb then
local x,y,h=list.x,list.y,list.h
local hot=tap("people:scroll",x-20,y,40,h)
local c=if hot or list.drag then white else acid
line(x,y,x-2,y+h,muted,2,.62)
line(x+4,y+3,x+2,y+h*.61,muted,1,.36)
local z=y+list.thumb
line(x-2,z+3,x,z+list.size-3,c,9)
line(x+5,z+5,x+4,z+list.size-5,c,2)
for j=-1,1 do
local m=z+list.size*.5+j*6
line(x-10,m+2,x+9,m-2,c,3)
end
end
if not p then label(v.foot or "No encounters",41,list.y+13,370,muted,face(25,true))end
end
if p then
local r,m=p.report or{},v.memory or{}
local state=if p.status=="Dead" then "Dead" else r.outcome or p.status or ""
head(p.name,478,32,536,family(p.owner),43)
local role=p.role and p.role~="" and p.role~=p.group
label(if role then p.group.."   /   "..p.role else p.group,1025,50,392,family(p.owner),face(26,2),1)
local _,bearing,located,estimated,segment=Figure.draw(line,dot,rect,467,143,427,586,r,Figure.subject(p),state=="Dead",angle or .38,1,stroke,ox,oy,k)
local caption=if bearing then(if estimated then "Estimated point and direction" elseif segment and not r.path then "Simulated path" else "Estimated direction")
elseif r.region then(if located then "Direction unavailable" else "Region only   /   No exact impact point")else nil
label(state,487,if caption then 732 else 749,387,if state=="Dead" then{1,.35,.27}elseif state=="Wounded" then{1,.84,.28}else acid,face(27,3),.5)
label(r.part or r.region or(if p.waiting then "Outcome pending" elseif r.outcome then "Impact location unknown" else ""),
487,if caption then 769 else 794,387,white,face(22),.5)
if caption then label(caption,488,800,385,if bearing then{1,.83,.44}else muted,face(19),.5)end
local y=145
local shown=portrait(p)
if(v.contactCount or 0)>0 and not col and not v.linkedHeadline then
local both=v.hasCars and v.hasNotes
local function history(key,title,x,active)
local size=if both then 225 else 460
local on=tap(key,x,87,size,43)
label(if v.memoryAt and active then "Back to details" else title,x,92,size,
if on or v.memoryAt and active then white else acid,face(24,3),1)
end
if v.hasNotes then history("memories","History",940,not v.motorLog)end
if v.hasCars then history("vehicles","Vehicles",if both then 1175 else 940,v.motorLog)end
end
local seen={}
local key,body=face(21,2),face(19)
local function note(title,s,headline)
if not s or s=="" or seen[s]or y>790 then return end
local narrow=shown and y<404
local span=if narrow then 245 else 460
local gutter=math.max(124,width(title,key)+14)
local stacked=narrow or headline or gutter>174
if stacked then gutter=0 end
local first=if stacked then y+25 else y+1
local rows=math.min(3,math.floor((824-first)/23))
if rows<1 then return end
seen[s]=true
label(title,938,y,if stacked then span else gutter-9,acid,if headline then face(21,3)else key)
y=paragraph(s,938+gutter,first,span-gutter,white,body,23,rows)+9
end
if v.memoryAt then
local start=if shown then 409 else 155
for i,item in ipairs(v.memories)do
local top=start+(i-1)*84
label(v.eventAges[i],938,top,460,acid,key)
paragraph(item.text,938,top+27,460,white,body,23,2)
end
local function jump(id,text,x)
local on=tap(id,x,757,123,53)
label(text,x,765,123,if on then white else acid,face(23,3),.5)
end
if v.memoryAt>0 then jump("newer","Newer",925)end
if v.memoryAt+#v.memories<v.contactCount then jump("older","Older",1274)end
label((v.memoryAt+1).."–"..(v.memoryAt+#v.memories).." of "..v.contactCount,1054,768,207,white,key,.5)
else
note("Last seen",p.where.."   /   "..p.age)
note("Lead",m.lead,true)
note("Finances",v.circumstances)
if v.vehicle then note("Vehicle",v.vehicle.kind.." · "..v.vehicle.label)end
local bond=m.detail or m.bond
local cue=state~="Dead" and m.read
if cue and bond and bond:sub(1,#cue.tag+7)==cue.tag.."   /   " then
bond=bond:sub(#cue.tag+8)
end
if not cue or cue.tag~=bond then note(if m.rival then "Rival" else "Relationship",bond)end
if cue then note(cue.tag,cue.cue)end
local recent=m.latest or(not m.turn and m.first)
note("Latest",recent or(p.sighting and p.sighting.text),true)
local hint
if state~="Dead" and m.trait and(not m.arc or m.arc==m.trait)then
if p.owner=="Crew" then
hint=if p.role=="Bodyguard" then Team.perks[m.trait]else Team.management[m.trait]
elseif questioning and colors[p.owner]and(m.rival or(m.trait~="Hotheaded" and m.trait~="Resourceful"))then
hint=questioning[m.trait]
end
end
note("Personality",if hint then m.trait.."  /  "..hint else m.arc or m.trait)
if p.owner=="Crew" and m.trust and state~="Dead" then note("Trust",m.trust.."/5")end
if r.answer then
local printed=false
for answer in r.answer:gmatch("[^\r\n]+")do
if seen[answer]then continue end
if not printed then
if y>767 then break end
label("Questioning",938,y,if shown and y<404 then 245 else 460,acid,face(21,3))
y+=26 printed=true
end
local rows=math.min(2,math.floor((824-y)/23))
if rows<1 then break end
seen[answer]=true
dot(943,y+12,3,acid)
y=paragraph(answer,957,y,if shown and y<404 then 226 else 442,white,body,23,rows)+4
end
if printed then y+=6 end
end
note(if r.equipped then "Equipped" else "Weapon",r.caption)
note("Simulated path",r.path)
if r.severity then note("Estimated injury",r.injury)end
if r.frames and#r.frames>1 then
local parts={}
local last,n
for _,f in ipairs(r.frames)do
local part=f.part or f.region
if not part then continue end
if part==last then n+=1 parts[#parts]=part.." x"..n
else last,n=part,1 table.insert(parts,part)end
end
note("Hit history",(r.hitCount or#r.frames).."   "..table.concat(parts," / "))
end
note("Turning point",m.change or m.turn)
for k,e in ipairs(v.memories or{})do
note(if k==1 then(v.contactCount.." events")else "Earlier",e.text)
end
note("Former gang",v.formerGang)
note("First meeting",m.first)
note("Nickname",m.earned)
note("John Dog's file",p.life)
end
end
control(34,844,398,if v.buttons then v.buttons.back else "Backspace",if col then "Done" elseif v.linkedHeadline then "News" else "Wall",acid)
if not v.linkedHeadline then
control(495,844,394,"Up / Down",if col then "Move" elseif v.memoryAt then "History" else "Person",acid,.5)
if col then control(955,844,418,"Left / Right","Change",acid,1)
elseif v.onFilter then control(955,844,418,if v.buttons then v.buttons.accept else "Enter","Filters",acid,1)
elseif(v.contactCount or 0)>0 then control(955,844,418,if v.buttons then v.buttons.accept else "Enter",if v.memoryAt then "Details" else "History",acid,1)end
end
end
end)()

local Interface=(function()
local Display={newPortrait=Portrait.new}
local white,body,muted={.97,.97,.97},{.92,.93,.94},{.76,.79,.81}
local ink,panel,tile,rule={.018,.024,.034},{.046,.055,.071},{.14,.16,.18},{.235,.255,.28}
local mint,gold,red={.57,.90,.68},{1,.77,.35},{1,.47,.43}
local selection={.094,.235,.289}
local accent,lilac={.41,.87,.95},{.83,.85,.87}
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
local names={}
local tagged,tagCount={},0
function Display.useGroups(groups)
table.clear(tagged)tagCount=0
if groups.Crew and groups.Crew.tint then colors.Crew=groups.Crew.tint end
if groups.Crew and groups.Crew.crest then content.emblems.art.Crew=groups.Crew.crest end
table.clear(names)names.s4s=colors.S4S
for id,g in pairs(groups)do
if id~="Vacant" and colors[id]and g.label~="" then names[g.label:lower()]=colors[id]end
end
end
local function mentions(s)
if tagged[s]~=nil then return tagged[s]end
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
if#s<=384 then
if tagCount>=512 then table.clear(tagged)tagCount=0 end
tagged[s]=hits or false tagCount+=1
end
return hits
end
local tabs={[1]="Contracts",[3]="Crew",[4]="Map",[5]="People",[6]="News",[7]="Options"}
Display.order={1,3,4,5,6,7}
Display.tabCount=#Display.order
Display.noticeCount=2
local portrait={}
do
local spans=[==[DUBQ$4/3,,*+$5/3GWCRBVCQ$I;F0-+-$;28$N;GDWCRAVCR$=4;3,+,$704CWCR?WCR$K=H$/-/4+**$0,/$G7ABXCR>WCR$A7>8*)*$H7B$hG[@XCR=WCR$8269+**$8/5$Q<I$hFZ?WCR<WCR$615:*)*$4.2$M:F%eFY>WCR;WCR$2.1=+)*$B5>%eFY=WCR:WCR$4/3?*)*$=39%bEW<WCR9WCR$I;FA*)*$K9E$hFZ<WCR9WCR$504B*)*$T=K$fFZ;WCR8WCR$K=H-*)*&%%%6*)*$:07$gG[;WCR8XCR$827,*)*'&&&6)()$7.4$U=L$gG[:WCR8WCR,*)*'%%%7*)*$0+/$C5>$hG[:WCR7XCR$D9AB)()'/+.$[@P$eGZ9WCR7XCR$1-0.'''8+*+&=2:$L8E$jG]9XCR6XCR$D8AE)()&Q;I%eEY8XCR6XCS$/,/E)()$7/5&`BU$jH]8XCS5YDS$M=HC)))'-*-$;07'dEX7YCS5ZDS$=4:D)()$.+.%<29$-),$=29$^BS%jH\7YCS5ZET$-*-%&%&C('($0,/%H8B%=19&eFZ6YDS5ZES%%%%0*)*8&&&$+)+$:28&N9G$_BT$jI]6ZDS4[ET$A6=%'''.+*+<&&&$1,0$N9F$[@Q$N;G7[DT4[ET$0,/$'&'5*)*7$$$$.*-$L:E$_BT$H7B$gG[5[DT4\ET6)()9$$$$*(*$H8C7\DT3\FT$M>H+'''+*)*>$$$$@3<$^AS$gGZ4\ET3]FU$=4:*'&&)*)*B$$$$5-3$Z@P4]EU3]FU%*(*'%%%*)()D$$$$.)-4]EU2^FU$D8AR%%%$907$fHZ2[ET2^FU$3.2,)()J$$$.\ET'N>L$C:E1^GU$SAM*+*+M$$$$?3;,]FU%L=K'C9E1^GU$?5<)+)+N$$$$+(+-]EU$R?N'A8C1^FU(,*,Q$$$+]EU'M=J&>7B0_GU$D8@'+*+R$$$*^FU+D9E0_GU$5/3&*)*R$$$$/*.*^FU&R@M(C9D0_GU%+*+S$$$$)')$C5?-]ET(D:E/`GU$K;D%)()S$$$$*(*$U?L+_FT*C9E/`GU$5/3$)()T$$$$/*.+`FT+D9E/`GTU$$$$*(*$G8A*aGT,J<H.aGT$S@JT$$$%,),+`FS(S@M%ZCQ$L=J$^EQ.aGT$Q?HS$$$%+)+$K9D(aGS'UAM)^ER$Q@L$aFS.bGT$S?IS$$$%/+/(aFS'J<H*`FS$T@M$bGS/bGSR$$$%+),$T=J'dGS$VAM'F:F%T@L(bGS$VBM$eHT/cGS$:15Q$$$$+),$=2:'dGT%UAL(G:F)bFS$WBN$eHT/cGS$WAJP$$$%.*.)aEQ)K<G%WAM'aFR$XBN$gIT0dGR$C6;O%$%$,),$O:H)eGR&T?K(I;F$WAM(aFQ1eGR$2-/M%%%$*(+$<19)fGS$XAL,Q>I%cFQ%ZCN$hHS1fGQ$O;BL%%%$*(*$0+/$L9E$^BQ(eFP+YAL'bEP%[CM$hHR1hGP$D6:L%%%$-*-$G6B$6-3-fFO$XAK*eFP%\BM$iGQ1iGO$1-/K%%%$-*-$C4>$2+/$H7B-jGO$\CL(gGP'XAK$jGP0jGN$[@F&*)*H%%%$.*.%;18$'&'$_BQ-kHN$]CL(fFN&K<F$U?I$dEN0kGM$X>C&+*+G%%%$.*.%;07$$$$$7.4.mHN$]BK&hFM)K;E$V?I1mFL'+**E%$$$,),%6.3%%%%$P;I$nHT-nGL$]BJ%lGL$^BJ*N<F/nGK$D67$-+,H%%%&0+/%%$$$-),$T=L$hEY-oGK$]BI%jEK+Q=G-pGJ$Q:<$/,-$**+H%%%&0+/&%%%%?2;%Y>P%mHX*pGJ$`CI$oGK+]AH$gEK+rGI$I78&,+,H%%%&.*-&%$%$)'*$M9G$&%&$G6C%1+0$G7B$Z@Q%nGT&rGI%eDH*kEI$ZAI%oHK(tHI$\>?$@34(*)*G%%%&,),'%%%%4-2%*(*$0*/$G5A$[>Q'hFZ%rGM%eDH)pGI$gEJ$YAH%qHK%uII$kDD$K78$1-.)+*+&%%%E%%%%+(+(%%%$3,1&&%%$F5A$]?S&J7D$T<K'hFX$hEK(sGH%gDH$ZAH%rHJ$tHI$N89,***G%%%%*(*(%%%$*')%%%$$3,1$P:I$C4?)*(*$?2:$M9F$[@P%lHY'tGI%hDG$\AG%tHI$6/0,+*+G%%%-&%%%9/6,'&'%1+/$=29$R<J$_CT$oIY%tHI&dCG%uHH-+*+&%%%M%%%$.*.,('($3-2$?3;%Z@P)iFY$iDH%`AF%vGG,+*+'%%%A%%%6&&&+0,/%=2:$L9E&dDX%cCI%vGF,+*+'%%%@%%%4%%%2+)+$:17$Q;I%gEU%vHG,*)*T&%&6+)+$K:E$iGV$vIJ,)))&%%%P&&&8+)+$<18$hGT%*)*%%%%(*)*&%%%%*)*N&&&9+)+$F7@$,+,&&&&(*)*&&%&%*)*R&&&)*)*/))*$6.3$*)*&&&&['&''+*+(%%%.*)*_&&&&*)*)&%&-))*$/,.&&&&['&'&*)*)%%%'***+)()&&%&%+*+R&&&&***'&&&%+*+)%%%'***+((($.+-^'&&$+*+*&%&&+*+'%%%)*)*U&&&'*)*'%%%%*)*)%%%&**+(&%&))()s'&'s'&'s'''s'''s'''s'''s''']==]
local x,y=0,0
for i=1,#spans,4 do
local n,r,g,b=string.byte(spans,i,i+3)
local stop=x+n-35
table.insert(portrait,{x,y,stop,(r-35)/85,(g-35)/85,(b-35)/85})
x=stop
if x==80 then x=0 y+=1 end
end
assert(x==0 and y==80,"Portrait data incomplete")
end
local sites=components.siteView
local shore,landColor,coastline,landBands=sites.shore,sites.land,sites.coastline,sites.bands
local fontCache,probes={},{}
local fontHost,dispatch=nil,0
function Display.beginText(ui)
dispatch+=1
table.clear(probes)
if ui.load_font~=fontHost then
table.clear(fontCache)
fontHost=ui.load_font
end
end
local ladder={
[0]={8,13,18,23,34},
[1]={18,20,24,36},
[2]={7,12,18,25,37},
[3]={8,14,22,32,48},
[4]={7,12,18,23,28,40},
[5]={7,12,18,24,33},
}
local nativeSizes={
[2]={[14]=true,[15]=true,[16]=true,[17]=true,[19]=true,[21]=true,[24]=true,[25]=true,[28]=true,[35]=true},
[3]={[31]=true,[39]=true,[41]=true},
[4]={[18]=true,[21]=true,[24]=true,[28]=true},
[5]={[18]=true,[21]=true,[24]=true},
}
local family={[0]="Inter-Regular",[1]="Inter-SemiBold",[2]="BarlowCondensed-Bold",
[3]="PermanentMarker-Regular",[4]="PatrickHand-Regular",[5]="PatrickHand-Mission"}
local function styleOf(bold)
return if bold==true then 1 else bold or 0
end
local function zoomFont(n,bold,k)
local best,d
for _,size in ipairs(ladder[bold or 0])do
local distance=math.abs(n-size)
if not d or distance<d then best=size d=distance end
end
return math.clamp(math.floor(best*k+.5),6,128)
end
local function font(ui,px,bold)
if not ui.load_font then return nil end
local style=styleOf(bold)
local key=style*1000+px
if fontCache[key]==nil then
local ok,id=pcall(ui.load_font,"InPerpetuityFonts/"..family[style]..".ttf",px)
fontCache[key]=if ok and id then id else false
end
local id=fontCache[key]
if not id then
local best
for i,h in pairs(fontCache)do
local d=math.abs(i-key)
if h and i*key>0 and d<128 and(not best or d<best)then id=h best=d end
end
end
if id then
local m=probes[id]
if not m then m=ui.measure_text("M",id)probes[id]=m end
if m>0 then return id end
end
return nil
end

local design={}
local function lettering(n,style)
local key=style*1000+n
local f=design[key]
if not f then
f={size=n,style=style}
design[key]=f
end
return f
end

local advances={
[2]="<AEUK^T:CCFJ=D=IKAJJMJJHJJA>JJJJ^MLLMJILM>KMJQOLLLLKLMMYMLIEIEII=KKJKJBJK==K=YKKKKCIAKJUJIFE;EM<AJORP;JF_BLJ0JDFJ@A=KO>99BL[Y`JMMMMMM]LJJJJ>>>>NOLLLLLHQMMMMLLLKKKKKKYJJJJJ;;;;KKKKKKKJKKKKKIKIYYLGT;;EE[BNHHHHHHF",
[3]="F@NZNWT@FFXS<U>HYCWRSSNSPP>?VSVQ\\ZYUSVS_ZOX_VjY]V]WSTZSlUNXGEHO[]SRONOKWSCPWPaRVOVPLMSMbNHQKDMSF@MSORBV]UKRZ0U]ARGF]R\\>]<KTZ]aQZZZZZZuUVVVVOOOOWY]]]]]M]ZZZZNYhSSSSSSiOOOOOCCCCPRVVVVVRVSSSSHSHymNSe<<IJ^BRFFFFMFA",
[4]=">?BKNWP:DFHM<H=IKFLKGIHNJF>>HRHFQMNQMKGML>FOFTPQMWKLLQRUTKNBIBFR=HIGGHFKI=>I@YKHJLGGEHHLKIJD;DP>=IQZL:GH^AMM0^H>M>=?>N<H<BNPSPGMMMMMMXQKKKK>>>>SPQQQQQMRQQQQKNPHHHHHHYGHHHH====LKHHHHHOIHHHHIKI_YKIW;=CBREM>>>>M>>",
[5]=">?CLOXQ:EFIN<I=JLFMLGJINKG>>HSIGRNORMKGNM>GPGUQRNXLLMRSVUKOCJBGS>HIHHHFKJ>>J@ZLIJMHHEIIMLJJE;DQ>=JR[M:HI_BMN0_I>M>>?>O<I<BOQTQGNNNNNNYRKKKK>>>>TQRRRRRNSRRRRKNQHHHHHHZHHHHH>>>>MLIIIIIPJIIIIJLJ`ZKJX<>CCSFN>>>>N>>",
}
local glyph="[%z\1-\127\194-\244][\128-\191]*"
local slots={}
for c=32,126 do slots[string.char(c)]=c-32 end
for c=160,255 do slots[string.char(192+math.floor(c/64),128+c%64)]=c-65 end
do
local n=191
for c in("ŒœŸ–—‘’“”…•€→←↑↓×✓°"):gmatch(glyph)do
slots[c]=slots[c]or n
n+=1
end
end
local measures={}
local pixelsByStyle={[0]={},[1]={},[2]={}}
local measureHost
local function stored(ring,widths,text)
local i=widths[text]
if i then ring.used[i]=true return ring.values[i]end
end
local function remember(ring,limit,widths,text,w)
local i=ring.at
for _=1,24 do
if not ring.used[i]then break end
ring.used[i]=nil
i=if i<limit then i+1 else 1
end
local old=ring.maps[i]
if old then old[ring.keys[i]]=nil end
widths[text]=i
ring.used[i],ring.values[i]=nil,w
ring.maps[i],ring.keys[i]=widths,text
ring.at=if i<limit then i+1 else 1
end
local pixelRing={at=1,maps={},keys={},used={},values={}}
local function pixelWidth(measure,s,style)
if measureHost~=measure then
for _,cache in pairs(pixelsByStyle)do table.clear(cache)end
measureHost=measure
pixelRing={at=1,maps={},keys={},used={},values={}}
end
local cache=pixelsByStyle[style]
local w=stored(pixelRing,cache,s)
if w then return w end
w=measure(s,32,style)
if w and w>0 and#s<=384 then remember(pixelRing,640,cache,s,w)end
return w
end
local strikes,widthRing={},{at=1,maps={},keys={},used={},values={}}
local plateW,plateH,plateSize
local function strikeWidth(ui,key,id,s,probe)
local cache=strikes[key]
if not cache or cache.id~=id or cache.host~=ui.measure_text or cache.probe~=probe then
cache={id=id,host=ui.measure_text,probe=probe,first=dispatch,widths={}}
strikes[key]=cache
end
local w=stored(widthRing,cache.widths,s)
if w then return w end
w=ui.measure_text(s,id)
if dispatch~=cache.first and w and w>0 and#s<=384 then
remember(widthRing,512,cache.widths,s,w)
end
return w
end
local function surfaceWidth(ui,s,id)
if s=="" then return 0 end
if not id then return ui.measure_text(s,id)end
return strikeWidth(ui,if type(id)=="number" then -id else id,id,s,probes[id])
end
Display.surfaceWidth=surfaceWidth
local function length(s,f)
local cache=measures[f.style]
if not cache or cache[1]>=640 then cache={0}measures[f.style]=cache end
local n=cache[s]
if n then return n*f.size/60 end
n=0
local a=advances[f.style]
for c in s:gmatch(glyph)do
local i=slots[c]
if not i then return end
n+=a:byte(i+1)-48
end
cache[s]=n cache[1]+=1
return n*f.size/60
end
local encoded,encodedCount,slotBytes={},0,{}
for c,i in pairs(slots)do slotBytes[c]=string.char(i)end
local function paintText(ui,text,x,y,em,r,g,b,alpha,style,sw,sh)
local a=advances[style]
local k=em/40
local top=y-10*k
local path="InPerpetuityWalls/lettering.png"
if top>=sh or top+64*k<=0 then return true end
local run=encoded[text]
if not run then
run=text:gsub(glyph,slotBytes)
if encodedCount>=320 then table.clear(encoded)encodedCount=0 end
if#text<=384 then encoded[text]=run encodedCount+=1 end
end
local push,draw,pop=ui.push_clip_rect,ui.draw_image,ui.pop_clip_rect
local cell=64*k
local d=math.max(0,top)
local h=math.min(sh,top+cell)-d
local atlasW,atlasH,origin=2048*k,1792*k,top-(style-2)*7*cell
for n=1,#run do
local i=string.byte(run,n)
local left=x-8*k
if left>=sw then break end
if i~=0 and i~=95 and left+cell>0 then
local u=math.max(0,left)
push(u,d,math.min(sw,left+cell)-u,h)
local ok=draw(path,left-(i%32)*cell,origin-math.floor(i/32)*cell,atlasW,atlasH,r,g,b,alpha)
pop()
if not ok then return false end
end
x+=(string.byte(a,i+1)-48)*em/60
end
return true
end
local function drawPage(ui,v,angle,region)
if not v.open and not v.toast and not v.notices and not v.tags and not v.contact and not v.talk and not v.ask and not v.follow and not v.homeHint and not v.siteCard and not v.diagnostic and not v.specialHealth and not v.timer then return end
local sw,sh=ui.viewport_size()
if sw<320 or sh<200 then return end
local scale=math.min(sw*.90/1440,sh*.845/900)
local hudScale=scale
local left,top=(sw-1440*scale)/2,(sh-900*scale)/2
local Yard=personnel.yard
local baseScale=math.min(sw/1600,sh/900)
local clip=(region or v.canvas)and ui.push_clip_rect and ui.pop_clip_rect
if region then
scale=baseScale*region.z
left,top=sw/2+(region.x-720)*scale,sh/2+(region.y-450)*scale
elseif v.open and v.wall or v.talk then
scale=baseScale
left,top=(sw-(if v.tabs or v.canvas then 1600 else 1440)*scale)/2,(sh-900*scale)/2
end
local printing=false
local function rawImage(name,x,y,w,h,a,tint,x1,y1,x2,y2)
if not ui.draw_image then return false end
if region and name:match("^tag%d$")then
if region.title<=0 then return true end
a=(a or 1)*region.title
end
if name=="terrain" and v.fog then
local ox,oy=left+x*scale,top+y*scale
local sx,sy=w*scale/304,h*scale/380
local runs=personnel.paintMap.runs(v.fog)
if#runs~=1 or runs[1][3]~=304 or runs[1][4]~=380 then
if not ui.push_clip_rect or not ui.pop_clip_rect then return true end
local x0,y0,xmax,ymax=0,0,sw,sh
if x1 then
x0,y0=math.max(0,left+x1*scale),math.max(0,top+y1*scale)
xmax,ymax=math.min(sw,left+x2*scale),math.min(sh,top+y2*scale)
end
for _,r in ipairs(runs)do
local l,t=math.max(x0,ox+r[1]*sx),math.max(y0,oy+r[2]*sy)
local right,bottom=math.min(xmax,ox+(r[1]+r[3])*sx),math.min(ymax,oy+(r[2]+r[4])*sy)
if l<right and t<bottom then
ui.push_clip_rect(l,t,right-l,bottom-t)
ui.draw_image("InPerpetuityWalls/terrain.png",ox,oy,w*scale,h*scale,1,1,1,a or 1)
ui.pop_clip_rect()
end
end
return true
end
end
local c=tint or{1,1,1}
local shown=ui.draw_image("InPerpetuityWalls/"..name..".png",left+x*scale,top+y*scale,w*scale,h*scale,c[1],c[2],c[3],a or 1)
if name=="paper" and not v.wall then printing=shown==true end
return shown
end
local function image(name,x,y,w,h,a,tint,x1,y1,x2,y2)
if a==0 or left+x*scale>=sw or top+y*scale>=sh or left+(x+w)*scale<=0 or top+(y+h)*scale<=0 then return true end
if not x1 or(x>=x1 and y>=y1 and x+w<=x2 and y+h<=y2)then return rawImage(name,x,y,w,h,a,tint)end
if x>=x2 or y>=y2 or x+w<=x1 or y+h<=y1 then return true end
if not ui.push_clip_rect or not ui.pop_clip_rect then return false end
ui.push_clip_rect(left+x1*scale,top+y1*scale,(x2-x1)*scale,(y2-y1)*scale)
local ok=rawImage(name,x,y,w,h,a,tint,x1,y1,x2,y2)
ui.pop_clip_rect()
return ok
end
local alpha=if v.open or v.talk then 1 else v.opacity or 1
local function rect(x,y,w,h,c,r,a)
if a==0 or alpha==0 then return end
if v.open and w>=105 and w>2*h then r=0 end
local u,z=left+x*scale,top+y*scale
local px,py=math.max(u,0),math.max(z,0)
local rw,rh=math.min(sw,u+w*scale)-px,math.min(sh,z+h*scale)-py
if rw<=0 or rh<=0 then return end
ui.draw_rect(px,py,rw,rh,c[1],c[2],c[3],(a or 1)*alpha,(r or 0)*scale)
end
local function dot(x,y,r,c)rect(x-r,y-r,r*2,r*2,c,r)end
local function line(x,y,u,z,c,thick,opacity)
if opacity==0 or alpha==0 then return end
x,y,u,z=left+x*scale,top+y*scale,left+u*scale,top+z*scale
if clip then
local pad=math.max(1,(thick or 1)*scale)
if(x<-pad and u<-pad)or(y<-pad and z<-pad)or(x>sw+pad and u>sw+pad)or(y>sh+pad and z>sh+pad)then return end
end
if not clip and(math.min(x,u)<0 or math.max(x,u)>sw or math.min(y,z)<0 or math.max(y,z)>sh)then return end
ui.draw_line(x,y,u,z,c[1],c[2],c[3],alpha*(opacity or 1),math.max(1,(thick or 1)*scale))
end
local textured=clip and ui.draw_image and ui.draw_text_px and ui.measure_text_px
local function face(n,bold)
local style=styleOf(bold)
if region or(v.canvas and textured)then return lettering(n,style)end
if not v.open and not v.talk then
n=if n<=19 then 18 elseif n<=21 then 20 elseif bold then 24 else 23
return font(ui,math.clamp(math.floor(n*scale+.5),10,128),bold)
end
local k=if style<=1 then hudScale else baseScale
return font(ui,zoomFont(n*scale/k,style,k),bold)
end
local small,normal,strong,big
if v.talk or(v.open and not v.canvas)then small,normal,strong,big=face(23),face(26),face(28,true),face(39,true)end
local function heading(n)return face(n,if n>=30 and v.wall then 3 else true)end
local translate=Locale.text
local wallText=region or(v.canvas and textured)
local pixels=wallText and ui.measure_text_px and ui.draw_text_px
local refs=wallText and{}
local function reference(f)
local r=refs[f.style]
if not r then
local k=if f.style<=1 then hudScale else baseScale
local size=zoomFont(25,f.style,k)
local id=font(ui,size,f.style)
local _,h=ui.measure_text("Hg",id)
r={id=id,size=if h and h>0 then h else size}
refs[f.style]=r
end
return r
end
local function width(s,f,literal)
if not literal then s=translate(s)end
if not wallText or not f then return surfaceWidth(ui,s,f)/scale end
if textured and f.style>=2 then
local w=length(s,f)
if w then return w end
end
if pixels and f.style<=1 then
local w=pixelWidth(ui.measure_text_px,s,f.style)
if w and w>0 then return w*f.size/32 end
end
local r=reference(f)
return ui.measure_text(s,r.id)*f.size/r.size
end
local function fit(s,span,f)
local measured=width(s,f,true)
if measured<=span then return s,measured end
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
local function label(s,x,y,w,c,f,align,literal)
if not s or s=="" then return end
if region and not f then f=face(22)end
if not literal then s=translate(s)end
if Locale.own and f and not literal then
local q=width(s,f,true)
if q>w then f=if wallText then lettering(math.max(math.floor(f.size*w/q),math.ceil(f.size*.7)),f.style)else face(18,true)end
end
local hits=if printing or c==ink or c==night or(c[1]<.19 and c[2]<.16)then nil else mentions(s)
local measured
s,measured=fit(s,w,f)
local fixed=if wallText then measured or width(s,f,true)else nil
if align then x+=(w-(fixed or measured or width(s,f,true)))*align end
local raster=f
local offset=0
local words=false
local usePx=pixels and f.style<=1
local sheet=textured and wallText and f.style>=2 and length(s,f)~=nil
if wallText and not usePx and not sheet then
local k=if f.style<=1 then hudScale else baseScale
local target=f.size*scale
local style=if f.style==1 and target<15*k then 0 else f.style
local size=zoomFont(target/k,style,k)
if size>target*1.05 then
local best=size
for _,n in ipairs(ladder[style])do
local candidate=math.clamp(math.floor(n*k+.5),6,128)
if candidate>=size then break end
best=candidate
end
size=best
end
raster=font(ui,size,style)
offset=(target-size)*.5
words=clip and fixed>230 and size<target*.97 and s:find(" ",1,true)
end
local function draw(a,b,tone)
if b<a or alpha==0 or(a==b and s:byte(a)==32)then return end
local px=x+(if a==1 then 0 else width(s:sub(1,a-1),f,true))
local r,g,bv=tone[1],tone[2],tone[3]
if printing then r,g,bv=0,0,0 end
local u,z,text=left+px*scale,top+y*scale+offset,s:sub(a,b)
if not wallText then u=math.floor(u)z=math.floor(z)end
if sheet then
if nativeSizes[f.style][f.size]and a==1 and b==#s and ui.load_font then
local px=math.floor(f.size*scale+.5)
local key=f.style*1000+px
if fontCache[key]==nil then font(ui,px,f.style)end
local id=fontCache[key]
if id then
local actual=strikeWidth(ui,key,id,text)
local goal=fixed*scale
if actual and actual>0 and actual<=w*scale and math.abs(actual-goal)<=goal*.14 then
ui.draw_text(u+(goal-actual)*(align or 0),z,text,r,g,bv,alpha,id)
return
end
end
end
if f.style==2 and a==1 and b==#s and#text>1 then
local em=f.size*scale
local px=pixelWidth(ui.measure_text_px,text,2)
if px and px>0 then
local size=math.min(em,w*scale*32/px)
if size>=em*.92 then
local tx=u+(fixed*scale-px*size/32)*(align or 0)
if ui.draw_text_px(tx,z+(em-size)*.5,text,size,r,g,bv,alpha,2,0)then return end
end
end
end
if paintText(ui,text,u,z,f.size*scale,r,g,bv,alpha,f.style,sw,sh)then return end
raster=reference(f).id
end
if usePx then
local n=f.size*scale
if(clip or(u>=0 and z>=0 and u+fixed*scale<=sw and z+n<=sh))
and ui.draw_text_px(u,z,text,n,r,g,bv,alpha,f.style,0)then return end
local size=zoomFont(n/hudScale,f.style,hudScale)
raster=font(ui,size,f.style)
end
if words then
local x0=u
for word,gap in text:gmatch("(%S+)(%s*)")do
ui.draw_text(x0,z,word,r,g,bv,alpha,raster)
x0+=width(word..gap,f,true)*scale
end
return
end
if region and align and a==1 and b==#s then
u+=(fixed*scale-ui.measure_text(text,raster))*align
end
if not clip and(region or v.canvas)then
local tw,th=ui.measure_text(text,raster)
if u<0 or z<0 or u+tw>sw or z+(th or 0)>sh then return end
end
ui.draw_text(u,z,text,r,g,bv,alpha,raster)
end
local start=1
if hits then
for _,h in ipairs(hits)do
if h[1]>#s then break end
draw(start,h[1]-1,c)
draw(h[1],h[2],h[3])
start=h[2]+1
end
end
draw(start,#s,c)
end
local function paragraph(s,x,y,w,c,f,row,limit,align)
s=translate(s)
if Locale.own and f and width(s,f,true)>w*limit*.92 then f=if wallText then lettering(math.max(math.floor(f.size*w*limit*.92/width(s,f,true)),math.ceil(f.size*.72)),f.style)else face(18)end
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
local function attitude(d)
if d=="Hates you" or d=="Dislikes you" or d=="Rival" then return red end
if d=="Likes you" or d=="Respects you" then return mint end
return body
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
local function control(x,y,w,key,verb,c,align,big)
if region then return end
local gap=if big then 51 else 20
local n=if big then 31 else 27
local f=face(n,3)
local vf=if big then face(44,3)else f
local kw,vw=keyWidth(key,f),width(verb,vf)
while kw+vw+gap>w-8 and n>18 do
if big and vf~=f then vf=f
else n=if n>27 then 27 else n-3 f=face(n,3)vf=f end
kw,vw=keyWidth(key,f),width(verb,vf)
end
local stacked=kw+vw+gap>w-8
if stacked then
if vw>w-5 then vf=face(23,2)end
vw=math.min(width(verb,vf)+4,w)
else
vw+=4
x+=math.max(0,w-kw-vw-gap-4)*(align or 0)
end
local u=x+(if stacked then(w-kw)/2 else 0)
local z=y-(if stacked then 22 elseif big then 13 else n*.5)
local sx=if stacked then x+(w-vw)/2 else x+kw+gap
local sy=if stacked then y+1 elseif big and vf~=f then y-25 else y-n*.5-2
keyText(key,u,z,kw+3,if big then white else c,f,night)
local paper=if big then c else white
label(verb,sx,sy,vw,paper,vf)
if not stacked then
local a,b=u+kw+4,y+2
if big then
line(a+6,b+3,a+34,b-2,c,5)
line(a+25,b-10,a+36,b-2,c,4)
line(a+22,b+9,a+36,b-2,c,4)
else
line(a+2,b+6,a+9,b-7,c,3)
end
local l,r=if big then sx-6 else u-2,if big then sx+vw+2 else u+kw
local q=y+(if big then 26 else 17)
line(l,q+3,r,q-3,c,if big then 6 else 3)
line(l+(r-l)*.24,q+6,r+5,q-3,c,if big then 3 else 1.5)
if big then
dot(l-7,q+5,2.8,c)
dot(r+10,q-5,2,c)
line(l+18,q+2,l+17,q+13,c,3)
end
end
end
if v.talk then
local t=v.talk
if t.house then
return modules.gameplay.home.draw(v,rect,dot,line,label,face,paragraph,width,image,control,personnel.crewName,colors,white,body,muted,mint,gold,night,translate)
end
local tone=colors[t.owner]or mint
local items=if t.sub then t.approaches else t.items
local y=474
local l,w=-left/scale,sw/scale
for i=1,10 do rect(l,y-194+16*i,w,16,night,0,.088*i-.022)end
rect(l,y-18,w,(sh-top)/scale-y+18,night,0,.88)
local function signed(n)return if n==0 then "0" else(if n>0 then "+" else "")..n end
local function fit(s,x,pos,span,tint,size,style,align)
local f=face(size,style)
if width(s,f)>span then f=face(math.max(18,size-4),style)end
label(s,x,pos,span,tint,f,align)
end
local state=if t.chat then "Conversation" elseif t.down==false then "Wounded" else "Incapacitated"
fit(t.name,28,y-4,448,white,36,2)
fit(t.group.."   /   "..t.rank,29,y+40,459,tone,25,2)
fit(t.trait.."   /   "..state..(if t.motive then "   /   "..t.motive else ""),29,y+73,460,body,21,false)
if t.chat then
if t.owner=="Crew" then
fit("Trust   "..(t.actor.identity.trust or 1).." / 5",28,y+126,448,mint,26,2)
end
local detail=t.items[t.row].note
if detail then paragraph(detail,28,y+180,448,tone,face(22,true),26,2)end
else
local score=t.resolve or t.fear
label("Willingness",28,y+126,322,white,face(28,2))
label(score.." / 100",347,y+125,127,mint,face(28,2),1)
for i=1,20 do
local x=20+22.5*i
local active=score>=5*i-2
line(x-9,y+183,x-1,y+166,if active then mint else muted,if active then 6 else 2)
end
local mood=if t.fear>=80 then "Terrified" elseif t.fear>=55 then "Shaken" else "Guarded"
label("Fear  "..t.fear,28,y+202,125,gold,face(23,2))
fit(mood..(if t.cue then "  /  "..t.cue else ""),151,y+203,323,body,20,false,1)
fit("Trust   "..signed(t.trust or 0).."     /     Loyalty   "..signed(t.loyalty or 0),28,y+235,453,muted,20,false)
if t.sub and questioning[t.trait]and(t.actor.identity.tier or(t.trait~="Hotheaded" and t.trait~="Resourceful"))then
paragraph(questioning[t.trait],28,y+285,448,tone,face(22,true),26,2)
end
end
local result=if t.sub then "One approach per encounter" else t.revealed or t.result
if result then
fit(result,532,y,852,if t.result and not t.sub and t.result:find("(-",1,true)then gold else mint,24,2)
paragraph(t.prompt,532,y+32,858,white,face(21),24,3)
else
paragraph(t.prompt,532,y+3,858,white,face(26,true),30,3)
end
local checking=false
for i,item in ipairs(items)do
local row=y+107+43*(i-1)
if v.hit then v.hit((if t.sub then "tactic:" else "ask:")..i,498,row,900,43)end
local active=i==(t.sub or t.row)
local chance=not t.sub and t.chances[i]
local note,style=nil,muted
if chance then
local why=chance.reason
if not why then note=chance.odds.."% chance" style=gold
elseif why=="told" then note="Answered" style=mint
elseif why=="wait" then note="Wait   "..chance.seconds.."s"
elseif why=="unknown" then note="No raid intel"
elseif why=="noVacancy" then note="No vacancies"
elseif why=="vacant" then note="No boss"
elseif why=="noLead" then note="No new leads"
elseif chance.required then
note=(if why=="repeatAsk" then "Retry at " else "Need ")..chance.required.." willingness"
else note="Refused" end
elseif t.sub and t.preview then note=t.preview[i]style=if i==3 or t.remembered==i then gold else mint
elseif item.press then note=if t.press then "Already used" else "Choose approach" end
local title=if item.mercy and t.confirmMercy then "Confirm truce   /   Close contract without payment" elseif item.topic=="locate" then t.lookup or item[1]else item[1]
if active then
line(500,row+29,519,row+20,tone,3)line(504,row+11,519,row+20,tone,3)
image("swipe",528,row+36,math.clamp(width(title,face(25,2))+18,95,528),6,1,tone)
end
local blocked=(chance and chance.reason)or(item.press and t.press)
if active and blocked then checking=true end
fit(title,532,row+6,if note then 542 else 850,if blocked then muted elseif active then white else body,if active then 25 else 22,if active then 2 else false)
if note then
local x=math.clamp(567+width(title,face(25,2)),912,1081)
fit(note,x,row+6,1390-x,style,23,2,0)
end
end
local p=v.buttons
local mouse=v.pointer and v.pointer.free and not p
if not mouse then control(508,855,266,if p then "D-pad" else "W / S","Move",tone,0)end
control(788,855,290,if p then p.accept elseif mouse then "LMB" else "Enter",if checking then "Check" else "Select",tone,.5)
control(1080,855,319,if p then p.back elseif mouse then "RMB" else "Backspace",if t.sub then "Back" else "Leave",tone,1)
return
end
local function tagText(s,x,y,c,f)
x=math.floor(x+.5)y=math.floor(y+.5)
if type(f)=="table" and f.style then
if ui.draw_text_px(x,y,s,f.size,c[1],c[2],c[3],alpha,f.style,0)then return end
f=font(ui,zoomFont(f.size/hudScale,f.style,hudScale),f.style)
end
ui.draw_text(x,y,s,c[1],c[2],c[3],alpha,f)
end
local occupied={}
local function reserve(x,y,h)
table.insert(occupied,{left=x-6,top=y-4,bottom=y+h+4})
end
local woundedYellow={1,.90,.18}
local function nameplates(tags)
local size=(v.nameSize or 90)/100
local z=if region then region.z else 1
local lift=(v.nameHeight or 0)*hudScale*z
local function strike(n,style)
local px=math.max(10,math.round(n*size))
if z==1 then return font(ui,px,style)end
if pixels and ui.measure_text_px("M",px*z,style)>0 then return{size=px*z,style=style}end
return font(ui,zoomFont(px*z/hudScale,style,hudScale),style)
end
local title=strike(math.max(13,18*hudScale),1)
local caption=strike(math.max(11,14*hudScale),0)
local live=not(region or v.open or v.talk)
if live then
if sw~=plateW or sh~=plateH or size~=plateSize then
plateW,plateH,plateSize=sw,sh,size
strikes.name,strikes.caption=nil,nil
end
end
local function measure(s,f)
if type(f)=="table" and f.style then return ui.measure_text_px(s,f.size,f.style)end
if live and f then return strikeWidth(ui,if f==title then "name" else "caption",f,s)end
return ui.measure_text(s,f)
end
local row=math.ceil(math.max(12,math.ceil(math.max(16,21*hudScale)*size))*z)
local height=row*2+3
local used={}
local function free(x,y,r)
if x-r<4 or x+r>sw-4 or y<4 or y+height>sh-4 then return false end
for _,u in ipairs(used)do
if math.abs(x-u.x)<r+u.half and math.abs(y-u.y)<height then return false end
end
return true
end
for _,t in ipairs(tags)do
if not(t.x and t.y and t.x>0 and t.x<1 and t.y>0 and t.y<1)then continue end
local name=t.name
local wounded=t.info=="Wounded" or t.info:sub(-#" / Wounded")==" / Wounded"
local status=if wounded then translate("Wounded")else nil
local info=translate((if t.job then "Target / " else "")..(if wounded then t.info:sub(1,-1-#"Wounded")else t.info))
local tone=if t.job then gold else colors[t.owner]or body
local attitudeText=translate(t.disposition)
local wa=measure(name,title)
local wb=measure(if status then info..status else info,caption)
local attitudeWidth=if attitudeText then measure(attitudeText,caption)else 0
local wc=if attitudeText then attitudeWidth+math.ceil(14*hudScale*size*z)else 0
local half=math.min((sw-16)/2,math.ceil(math.max(wa,wb+wc)/2)+6)
local x,y=t.x*sw,t.y*sh-lift
if region and(x-half<4 or x+half>sw-4 or y-height-5<4 or y>sh-4)then continue end
local origin=math.clamp(y-height-5,5,sh-height-5)
local mid=math.clamp(x,half+5,sw-half-5)
local px,py
local step=(half+6)*(if mid<sw/2 then -1 else 1)
for _,dir in ipairs({-1,1})do
for n=0,#used do
local a=origin+dir*n*height
if a<4 or a+height>sh-4 then break end
local limit=sw-4-half
for _,b in ipairs(occupied)do
if a+height>b.top and a<b.bottom then limit=math.min(limit,b.left-half)end
end
local anchor=math.min(mid,limit)
if free(anchor,a,half)then px=anchor
elseif anchor+step<=limit and free(anchor+step,a,half)then px=anchor+step
elseif anchor-step<=limit and free(anchor-step,a,half)then px=anchor-step end
if px then py=a break end
end
if px then break end
end
if not py then continue end
table.insert(used,{x=px,y=py,half=half})
if px~=mid or py~=origin then
local tip=if py>origin then py-3 else py+height-3
local edge=math.clamp(x,px-half+9,px+half-9)
local dist=math.min(1,row/math.max(1,math.abs(y-tip),math.abs(x-edge)))
ui.draw_line(edge,tip,edge+(x-edge)*dist,tip+(y-tip)*dist,tone[1],tone[2],tone[3],alpha*.76,1)
end
tagText(name,px-wa/2,py,if t.job then gold else white,title)
if info~="" then tagText(info,px-(wb+wc)/2,py+row,tone,caption)end
if status then
tagText(status,px+(wb-wc)/2-measure(status,caption),py+row,woundedYellow,caption)
end
if attitudeText then tagText(attitudeText,px+(wb+wc)/2-attitudeWidth,py+row,attitude(t.disposition),caption)end
if t.job and t.focus and x>15 and x<sw-15 and y>2 and y<sh-10 then
for _,d in ipairs({-1,1})do ui.draw_line(x+7*d*size,y,x,y+5*size,gold[1],gold[2],gold[3],alpha,2*size)end
end
end
end
if not v.open and v.contact then
local p=v.contact
local x,y=.86*sw,.953*sh
local f=face(20,true)
local g=p.disposition and face(18)
local wa=surfaceWidth(ui,p.name,f)
local wb=if p.disposition then surfaceWidth(ui,p.disposition,g)else 0
reserve(x-math.max(wa,wb),y-24*scale,44*scale)
tagText(p.name,x-wa,y-24*scale,white,f)
if p.disposition then tagText(p.disposition,x-wb,y,attitude(p.disposition),g)end
end
local function alerts()
if v.specialHealth then
Extended.tactics.meter(v.specialHealth,rect,label,face,ink,white,gold,red)
reserve(left+565*scale,top+42*scale,34*scale)
end
if v.homeHint then
local h=v.homeHint
local f=face(25,2)
local prompt=if h.progress or h.expires then h.text else h.text.."    /    H   •   D-pad Left"
if h.expires and h.u and h.v and h.u>.025 and h.u<.975 and h.v>.05 and h.v<.95 then
local x,y=(h.u*sw-left)/scale,(h.v*sh-top)/scale
line(x-11,y-13,x,y,mint,4)
line(x+11,y-13,x,y,mint,4)
dot(x,y-17,4,white)
end
local span=math.max(215,width(prompt,f)+58)
local x=(sw*.5-left)/scale
local y=(sh*.887-top)/scale
reserve(sw*.5-span*scale*.5,top+(y-14)*scale,69*scale)
image("swipe",x-span*.58,y-8,span*1.16,54,.88,ink)
label(prompt,x-span*.5,y,span,white,f,.5)
if h.progress then line(x-span*.48,y+33,x+span*(h.progress-.5)*.96,y+33,mint,4)end
end
if v.ask or v.follow then
local prompt=if v.ask then(v.askVerb or "Question").."     "..v.ask.." or LT/L2 + D-pad Right" else v.follow
local f=face(21,true)
local span=width(prompt,f)+36
left=sw-(span+29)*scale
top=sh-217*scale
reserve(left,top,46*scale)
label(prompt,0,11,span,white,f,.5)
end
local bottom=242
if v.diagnostic then
left=sw-477*scale
top=sh-(bottom+120)*scale
reserve(left-15*scale,top-10*scale,140*scale)
for n,t in ipairs(v.diagnostic)do
label(t,0,(n-1)*24,433,if n==1 then mint else body,face(if n==1 then 21 else 18,n==1))
end
bottom+=162
elseif v.siteCard then
left=sw-407*scale
local height=if v.siteCard.attackers then 145 else 119
if v.siteCard.hint then height+=24 end
top=sh-(bottom+height)*scale
reserve(left,top,height*scale)
sites.draw(v.siteCard,face,width,rect,dot,line,label,content.emblems,colors,night,white,body,mint,red,gold)
bottom+=height+9
end
local notices=v.notices or(v.toast and{v.toast})
if not notices then return end
local head=if v.topMessages then(if v.specialHealth then .19 else .065)else .235
Notices.draw(notices,Display.noticeCount,0,face,width,rect,line,label,paragraph,badge,
function(w,offset,h,opacity,dx)
left=if v.topMessages then(sw-w*scale)/2 else sw-(w+29-dx)*scale
top=sh*head+(offset-h)*scale
alpha=opacity
reserve(left,top,h*scale)
end)
alpha=1
end
if not v.open then
alpha=1
alerts()
alpha=v.opacity or 1
if v.tags then nameplates(v.tags)end
if v.timer then
local s=translate(v.timer)
tagText(s,(sw-ui.measure_text(s,small))/2,14*scale,white,small)
end
return
end
if v.canvas then
return Yard.canvas(ui,v,angle,drawPage,personnel.pointer.regions,personnel.pointer.hub,tabs,Display.order,
rect,dot,line,label,face,image,control,baseScale,sw,sh)
end
if v.live and v.live.show then
Yard.live(v.live,sw,sh,scale,left,top,line,label,face)
return
end
if v.tabs and v.wall then
Yard.home(v,tabs,Display.order,rect,dot,line,label,face,image,-left/scale,-top/scale,sw/scale,sh/scale,colors.Crew,control)
return
end
local wallId=if v.people or v.inspect then 5 elseif v.team or v.naming then 3 elseif v.legend then 4 else v.tab
local accent=Yard.color(wallId)
local selection=if wallId==7 then{.02,.31,.16}elseif wallId==3 then{.59,.071,.25}else{.15,.29,.28}
local gold=accent
local section=heading(29)
local function headingFit(text,x,y,span,fg,size,align)
local f=heading(size)
if width(text,f)>span then f=heading(math.max(17,math.floor(size*span/width(text,f))))end
label(text,x,y,span,fg,f,align)
end
if region then Yard.ink(v,region.id,line,image,ui,left,top,scale)
else Yard.section(v,tabs,rect,dot,line,label,face,image,-left/scale,-top/scale,sw/scale,sh/scale)end
if v.explore then
personnel.paintMap.explore(v,rect,line,dot,image,label,face,sites,colors,0,0,1440,900,control,width,paragraph)
control(31,849,353,if v.buttons then v.buttons.back else "Backspace",v.back or "Wall",accent)
control(416,849,305,if v.pad then "Left stick" else "W A S D","Move",accent)
control(745,849,312,if v.pad then "Right stick" else "Wheel","Zoom",accent)
control(1060,849,335,if v.buttons then v.buttons.accept else "Enter",v.primary or "Select",accent,1)
return
end
if v.teamWall and modules.crewWall.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,control)then return end
if modules.paperWall.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,control,translate,if region then 1 else scale,personnel.broadcast,left,top,scale)then return end
local function preview(x,y)
local s,k=v.settings,v.selected
if s[3][2]=="Off" and k<=6 then
label("Floating names are off",x-266,y-47,532,muted,face(22),.5)
return
end
local all=s[4][2]=="Everyone nearby"
local target=s[4][2]=="Contract targets"
if k==8 then
for _,d in ipairs({-1,1})do line(x+188*d,y,x+235*d,y,muted,2)end
end
local original=alpha
alpha=v.opacity or 1
nameplates({{name=if all then "Maya Cruz" else "Noel Pierre",owner=if all then "Civilian" else "S4S",
info=if all then "Civilian / Met" elseif target then "Under escort" else "San4San / Captain",
job=target,disposition=if all then "Likes you" else "Hates you",
x=(left+x*scale)/sw,y=(top+y*scale)/sh}})
alpha=original
end
if personnel.wallOptions.draw(v,line,label,face,paragraph,image,control,dot,preview)then return end
if v.people and v.wall then
return Lineup(v,image,dot,line,label,face,width,control,colors,accent,white,muted,rect,paragraph,angle,function(p)
if v.studio and v.likeness and v.likeness.uid==p.uid then
return v.studio.draw(v.likeness,left+1208*scale,top+146*scale,190*scale,250*scale)
end
return false
end,questioning,region and clip and ui.draw_line,left,top,scale)
end
top-=62*scale
if v.alert then
paragraph(v.alert,1200,14,230,red,face(20),23,3)
elseif v.conflict then
local e=v.conflict
local c=signalColor[e.kind]
local hot=e.kind=="War"
line(1194,19,1191,86,c,3)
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
end
top+=62*scale
local pad=v.buttons
local confirm=if pad then pad.accept else "Enter"
local back=if pad then pad.back else "Backspace"
local function keycap(x,key,verb,w,primary)
control(x,841,w,key,verb,accent,if primary then 1 else 0)
end
if v.people and not v.linkedHeadline and not v.record then
return Lineup(v,image,dot,line,label,face,width,control,colors,accent,white,muted,function(p)return p.group.."  /  "..p.role end,Yard)
end
if v.inbox then
keycap(40,back,v.back,268)
if v.pane=="text" then
if v.scroll.last>0 then keycap(350,"Up / Down","Scroll",375)end
keycap(1040,confirm,"Done",354,true)
else
if v.total>1 then keycap(322,"Up / Down","Contracts",355)end
if v.primary then keycap(686,"Left / Right","Choose",369)end
if v.total>0 then keycap(1070,confirm,"Select",337,true)end
end
else
keycap(40,back,v.back,258)
if v.atlas then
keycap(316,"Up / Down",if v.atlas.selectedSite then "Site" else "Owner",290)
if not v.atlas.selectedSite then
keycap(632,"Left / Right","Choose",387)
for i,name in ipairs({"Sites","Family","Map","Map Key"})do
local x=51+(i-1)*280
local active=v.mapAction==i
label(name,x,66,264,if active then accent else muted,face(28,2))
if active then image("swipe",x,101,math.min(230,width(name,face(28,2))+7),6,.96,accent)end
end
end
elseif v.tree then
if v.nav then keycap(316,"Up / Down",v.nav,310)end
if not v.tree.focus and v.tree.operation then
keycap(639,"Left / Right","Choose",428)
for i,s in ipairs({"Set GPS","Officers","Raid"})do
if i~=3 or not v.tree.crew then label(s,368+260*(i-1),64,237,if i==v.familyAction then accent else muted,face(28,2))end
end
end
elseif v.tabs then keycap(316,if pad then "D-pad" else "<  >","Change tab",410)
elseif v.naming then
keycap(316,if pad then "D-pad" else "W A S D","Move",330)
elseif v.team then
if v.team.cash and v.team.cash.picking then
if not v.team.cash.confirm then keycap(313,"Up / Down","Amount",316)end
elseif v.team.cursor then -- selection remains on the section strip
else keycap(313,"Up / Down","Move",295)end
if not v.team.posting and not v.team.manage and not(v.team.cash and v.team.cash.picking)then keycap(626,"Left / Right",if v.team.style and not v.team.cursor then "Change" else "Section",389)end
elseif v.inspect then
if v.selectHit then keycap(316,"Up / Down","Choose hit",420)
else
keycap(316,"Left / Right","Rotate",364)
keycap(713,"Up / Down","Zoom",334)
end
elseif v.linkedStory then
keycap(316,"Up / Down","Story",306)
if v.earlier then keycap(640,"Left / Right","Choose",425)end
elseif v.linkedHeadline then
elseif v.settingSections and not v.editing then
keycap(316,"Up / Down",v.nav,313)
keycap(643,"Left / Right","Section",414)
elseif v.nav then
keycap(316,if v.editing then "Left / Right" else "Up / Down",v.nav,478)
elseif v.secondary then keycap(316,"<  >","Choose",390)end
if v.tabs then
keycap(1055,confirm,if v.atlas then "Choose owner" else "Open "..tabs[v.tab],345,true)
elseif v.primary and v.secondary then
keycap(856,if v.secondarySelected then "<" else confirm,v.primary,245,not v.secondarySelected)
keycap(1123,if v.secondarySelected then confirm else ">",v.secondary,277,v.secondarySelected)
elseif v.primary then
keycap(1095,confirm,v.primary,305,true)
elseif v.foot and not v.news then label(v.foot,if v.earlier or v.linkedStory then 1000 else 866,831,if v.earlier or v.linkedStory then 400 else 534,muted,small,1)end
end

local function rail(x,y,h,n,start,total)
if not total or total<=n then return end
local z=y+11+(h-22)*(start-1)/(total-n)
dot(x,z,4.4,accent)dot(x-2,z+8,2.4,accent)dot(x+1,z+14,1.6,accent)
end
local function listRow(i,selected,y,w,h,inactive)
local active=selected==i

if active then
local col=if inactive then body else accent
local z=y+h*.5
if wallId==7 then
label(">>",7,y+3,44,accent,face(29,2),nil,true)
else
line(7,z+3,41,z-2,col,4)
line(29,z-11,41,z-2,col,5)
line(24,z+12,41,z-2,col,4)
image("swipe",43,y+h-4,math.min(w*.53,314),7,.91,col)
end
end
return active
end
local playerX,playerY
local function locator(x,y,w,h,z)
local project=sites.locator(rect,line,label,face,muted,x,y,w,h,z,image)
if v.mapPlayer then playerX,playerY=project(v.mapPlayer)end
return project
end
local function finishMap()
if playerX then personnel.paintMap.player(playerX,playerY,v.wallTime,line,dot,true)end
end
if v.order then components.orders.draw(v.order,rect,line,dot,label,paragraph,face,headingFit,colors,locator,ink,white,muted,body,rule,mint,gold,red)finishMap()return end
if v.legend then return content.mapKey(v.legend,rect,dot,line,label,face,colors,night,white,body,muted,rule,badge)end
if v.atlas and personnel.paintMap.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,badge,content.emblems,sites)then return end
if v.atlas or v.ops then content.atlas(v,rect,dot,line,label,face,heading,colors,landBands,coastline,shore,landColor,night,rule,white,muted,accent,badge,paragraph,width,rail,listRow,signalColor,mint,gold,body,locator)finishMap()return end
if v.naming then return personnel.crewName.draw(v.naming,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,accent,mint,lilac,image)end
if v.team then content.crewPanel(v.team,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,accent,mint,lilac,rail,listRow,width,v.tabs,locator,components.funds,content.emblems,image)finishMap()return end
if v.inbox then
local function drawContact()
if image("john",510,114,86,91)then return end
local px,py,step=math.round(left+523*scale),math.round(top+128*scale),64*scale/80
for _,s in ipairs(portrait)do
local dx=math.sqrt(1600-(s[2]+.5-40)^2)
local x,y=math.round(math.max(40-dx,s[1])*step),math.round(s[2]*step)
local w,h=math.round(math.min(40+dx,s[3])*step)-x,math.round((s[2]+1)*step)-y
if w>0 and h>0 then ui.draw_rect(px+x,py+y,w,h,s[4],s[5],s[6],1,0)end
end
end
return content.inbox(v,portrait,rect,dot,line,label,paragraph,face,width,rail,listRow,
white,body,muted,ink,panel,tile,rule,selection,accent,mint,gold,red,scale,drawContact,translate,Locale.code,image)
end
local function affiliation(p)
return if p.role=="Police officer" then p.role else p.group.."    /    "..p.role
end
local function condition(t)
return if t=="Dead" then red elseif t=="Wounded" or t=="Incapacitated" then gold else mint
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
if v.inspect then
local p=v.inspect
local r=p.report or{}
local state=health(p)
local tint=condition(state)
local frames=r.frames
local multi=frames and#frames>1
local hit=if frames then frames[v.frame]or r else r
local offset=if multi then 278 else 0
if multi then
label("Hit history",45,143,175,white,face(26,true))
label((#frames+1-v.frame).." / "..#frames,219,146,73,body,small,1)
local slot=260/#frames
for i=1,#frames do dot(40+(i-.5)*slot,186,if i==v.frame then 5 else 2,if i==v.frame then accent else muted)end
for i,item in ipairs(frames)do
local top=207+(i-1)*96
local on=i==v.frame
local active=on and v.selectHit
if on then image("news-mark",24,top-12,301,107,.87,accent)end
label(tostring(#frames+1-i),55,top+27,32,if active then white elseif on then accent else muted,strong,.5)
label(item.part or "Unknown",99,top+15,194,if on then white else body,face(21,true))
label(if i==1 then "Latest" elseif frames[1].t==item.t then "Same second" else(frames[1].t-item.t).."s earlier",99,top+48,191,if active then white else muted,face(20))
end
end
local mode,direction,located,estimated=Figure.draw(line,dot,rect,41+offset,139,782-offset,575,hit,Figure.subject(p),state=="Dead",angle or .38,v.zoom)
label(mode or "Pose unavailable",45+offset,730,356,muted,small)
label(string.format("%.2fx",v.zoom),692,729,130,white,face(22,true),1)
label(if v.selectHit then "Hit history" else "Inspect",873,125,359,accent,face(31,3))
label("#"..p.uid,1234,145,154,muted,small,1)
headingFit(p.name,873,176,515,white,43)
label(affiliation(p),873,227,515,colors[p.owner]or body,small)
lastSeen(p,873,277,515)
local which=if multi then "Hit "..(#frames+1-v.frame).." of "..#frames else "Hit"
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
label("Select a hit to rotate and zoom.",873,661,515,body,face(21,3))
elseif multi then
label("Back returns to hit history.",873,661,515,body,face(21,3))
end
end
return
end
if v.news then
return personnel.broadcast(v,rect,dot,line,label,face,paragraph,width,image)
end
if v.people then
local items,sel=v.people,v.selected
if v.linkedHeadline then
label("News",54,141,568,accent,face(31,3))
local y=paragraph(v.linkedHeadline,54,198,560,white,face(43,2),50,3)
paragraph(v.linkedBody or "",54,y+44,560,body,small,30,11)
if#items==0 then label("Record unavailable",710,332,640,muted,strong)return end
elseif v.record then
image("burst",67,130,614,604,.84,accent)
end
local p=items[sel]
if not p then return end
if v.live then label(if v.pad then "Hold confirm for live view" else "Hold Enter for live view",708,744,675,gold,face(21,3),1)end
do
local tone=colors[p.owner]or body
local m=v.memory
if v.formerGang then m=m or{}end
local r,state=p.report or{},health(p)
local x=if v.record then 677 else 927
local animal=p.owner=="Animal"
local shown=false
if v.record then
if animal then Figure.draw(line,dot,rect,153,175,432,460,r,Figure.subject(p),state=="Dead",angle or .38,1)
elseif v.studio and v.likeness and v.likeness.uid==p.uid then
shown=v.studio.draw(v.likeness,left+208*scale,top+182*scale,326*scale,407*scale)
end
if not animal and not shown then image("people",121,166,488,459,.95)end
elseif animal then
local mode=Figure.draw(line,dot,rect,710,208,188,198,r,Figure.subject(p),state=="Dead",angle or .38,1)
label(mode or "Pose unavailable",710,409,188,muted,face(18),.5)
else
if v.studio and v.likeness and v.likeness.uid==p.uid then
shown=v.studio.draw(v.likeness,left+708*scale,top+204*scale,192*scale,240*scale)
end
if not shown then x=710 end
end
local span=1387-x
label(if m and m.rival then "Rival" else state,x,182,span-329,if m and m.rival then gold else condition(state),face(27,3))
label("Last seen   /   "..p.age,1060,184,327,muted,face(24,2),1)
local f=if v.record and width(p.name,face(54,3))<=span then face(54,3)elseif width(p.name,face(44,3))<=span then face(44,3)else face(32,true)
if width(p.name,f)>span then f=face(24,true)end
label(p.name,x,225,span,white,f,nil,true)
local y=304
label(affiliation(p),x,y,span,tone,if width(affiliation(p),face(27,3))<span then face(27,3)else face(23,2))
label(p.where,x,y+42,span,body,face(26))
if v.record then label("#"..p.uid,160,668,428,accent,face(24,3),.5,true)end
local headline=if r.region then(if r.frames and#r.frames>1 then#r.frames.." hits" else "Hit").."   /   "..(r.part or r.region)
elseif r.outcome then "Impact location unknown" elseif p.sighting then "Visual identification" else "No injury recorded"
label(headline,x,409,span,if r.region then gold else muted,face(24,true))
local notes,rows={},0
local function note(title,text)
if not text or text=="" then return end
local lines=if width(text,face(20))>510 then 2 else 1
rows+=lines
table.insert(notes,{title,text,lines})
end
if m then
note("First meeting",m.first)
note("Former gang",v.formerGang)
note("Turning point",m.change or m.turn)
note(if m.rival then "Rival" else "Relationship",m.detail or m.bond)
if m.read then note(m.read.tag,m.read.cue)
elseif m.arc and m.arc~=m.trait then note("Personality",m.arc)else note("Latest",m.latest)end
local hint=if p.owner=="Crew" then Team.management[m.trait]else questioning[m.trait]
if hint then note("Trait",m.trait.."   /   "..hint)end
note("Nickname",m.earned)
end
if r.personal and p.status~="Dead" then note("Contact",if p.waiting then "Outcome pending" else "Remembers you")end
if r.joined then note("Recruited by",r.joined)end
if r.answer then
local tips=string.split(r.answer,"\n")
note("Questioning",if#tips>1 then#tips.." answers   /   Inspect for details" else tips[1])
end
note("Evidence",hitCaption(r))
if p.life then note("John Dog's file",p.life)
elseif p.sighting then note("Through optics",p.sighting.text)end
if rows==0 then note("History","No other encounters recorded.")end
local per=if v.record then 3 else 9
local pages=math.ceil(#notes/per)
local page=(v.memo or 0)%pages
if pages>1 and v.record then
control(400,841,600,"Up / Down","History",accent,.5)
label((page+1).." / "..pages,1180,445,206,accent,face(21,3),1)
end
local step=if v.record then 83 else math.min(55,math.floor(260/math.min(11,rows)))
y=475
for n=page*per+1,math.min(#notes,(page+1)*per)do
local item=notes[n]
local lines=if step<32 then 1 else item[3]
if v.record then
label(item[1],x,y,191,accent,if width(item[1],face(24,3))<191 then face(24,3)else face(23,2))
paragraph(item[2],x+202,y,span-202,body,face(23),29,2)
y+=step
else
label(item[1],710,y,155,accent,face(23,2))
paragraph(item[2],874,y,510,body,face(20),math.min(26,step),lines)
y+=step*lines
end
end
end
return
end

if v.settings then
local s,k=v.settings,v.selected
local groups=v.featureGroups or v.settingSections or{[1]="Gameplay and display"}
local opt=s[k]
local selectedGroup=groups[1]
for i=1,k do selectedGroup=groups[i]or selectedGroup end
label(selectedGroup,65,104,620,accent,face(35,2))
label(k.." / "..#s,656,112,128,muted,face(23,2),1)
local first=math.clamp(k-5,1,math.max(1,#s-10))
for i=first,math.min(first+10,#s)do
local item=s[i]
local y=175+(i-first)*56
local on=i==k
local c=if on then accent elseif not v.featureGroups and i==#s then red else white
if on then
label(">",28,y,29,accent,face(29,2),nil,true)
image("swipe",65,y+39,math.min(410,width(item[1],face(28,true))+6),5,.86,accent)
end
label(item[1],65,y,441,c,if width(item[1],strong)>441 then face(26,2)else face(24,true))
local status=item[2]or ""
if status=="Open" then status=">" end
label(status,520,y,264,if on then accent elseif status=="Off" then muted else body,face(26,2),1)
end
local val=opt[2]or ""
local lift=0
label(val,851,159+lift,534,if opt[2]=="Off" then muted else accent,if width(val,face(44,3))<526 then face(44,3)else face(31,2))
local nextY=paragraph(opt[3],853,231+lift,534,if v.update and v.update.state=="Update available" then gold else body,small,29,7)
if v.update then
local u=v.update
label("Installed",853,nextY+36,196,muted,small)
label(v.installed.." Alpha",1050,nextY+36,337,white,small,1)
label("Latest release",853,nextY+75,196,muted,small)
label(u.latest or "Unknown",1050,nextY+75,337,if u.latest then mint else muted,small,1)
if u.notes then
label("Release notes",853,nextY+141,534,accent,face(24,true))
paragraph(u.notes,853,nextY+185,534,body,small,29,8)
end
return
end
if v.featureGroups then
paragraph(v.featureNote or "Saved with this campaign.",853,nextY+41,531,if v.featureNote then gold else muted,small,29,4)
return
end
if k==1 then return end
if k==#s or opt[1]=="Campaign saving" then
label("Campaign",853,nextY+33,230,muted,small)
label(v.campaignSlot or v.slot,1089,nextY+33,297,white,small,1)
if opt[1]=="Campaign saving" then
label("Story / BuckMe",853,nextY+72,280,muted,small)
label(v.slot,1138,nextY+72,248,white,small,1)
end
return
end
if k==15 then return end
if opt[1]=="Language" then
for i,title in ipairs({"English","Deutsch","Français","Español","Português (Brasil)"})do
local y=nextY+30+50*(i-1)
local active=opt[2]==title
if active then image("swipe",856,y+39,195,9,1,accent)end
label(title,867,y+8,500,if active then accent else body,face(23,active),nil,true)
end
return
end
if k==16 then
if v.binding then label("Press a key",853,nextY+37,500,accent,face(26,true))end
label("Current key",853,nextY+103,230,muted,small)
label(v.activeKey,1089,nextY+103,297,white,small,1)
return
end
top+=math.min(0,nextY+33-461)*scale
label("Preview",853,461,347,white,face(24,3))
local x=1120
if k>=3 and k<=8 then
preview(x,650)
if k>=5 then
local n=if k==5 then(v.opacity-.2)/.8 elseif k==6 then(tonumber(opt[2]:match("%d+"))-15)/45
elseif k==7 then(v.nameSize-70)/60 else(v.nameHeight+20)/80
image("swipe",870,705,503,12,.4,muted)
if n>0 then image("swipe",870,704,503*n,14,.97,accent)end
dot(874+492*n,711,12,white)
label(({"20%","15 m","70%","-20"})[k-4],865,734,115,muted,face(18))
label(({"100%","60 m","130%","+60"})[k-4],1262,734,115,muted,face(18),1)
end
elseif k==2 or k==12 or opt[1]=="Contract sites" then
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
sites.draw({preview=true,id="M7",owner="M7",title="Nova Auto Junkyard",action="Alerted",status="Leader active",remaining=8},
face,width,rect,dot,line,label,content.emblems,colors,night,white,body,mint,red,gold)
else
for i,text in ipairs(sample)do
label(text,875,540+32*(i-1),490,if i==1 then white else body,face(if i==1 then 23 else 20,i==1))
end
end
end
return
end
if v.tree then
personnel.familyView(v,rect,line,dot,label,paragraph,headingFit,face,width,badge,colors,ink,panel,rule,white,body,muted,
selection,mint,red,gold,accent,lilac,officerPerk,Team.management,locator)
finishMap()return
end
label(v.kicker,55,162,1300,mint,normal)
label(v.title,55,216,1312,white,big)
local y=304
for i,s in ipairs(v.lines)do
local active=not v.tabs and i==v.history
if active then image("swipe",50,y+65,440,9,.95,accent)end
paragraph(s,71,y+12,1290,body,normal,28,2)
y+=78
end
end

function Display.prepareInk(view)
local c=view and view.open and view.canvas
local v=c and c.active and c.focus==1 and c.views[1]
if not v or not v.inbox then return end
if not v.typeset or v.inkCode~=Locale.code then
v.inkCode=Locale.code
local valid=true
local function advance(s,f)
local n=length(s,f)
if not n then valid=false return 0 end
return n
end
local q=modules.paperWall.typeset(v,lettering,advance,Locale.text,1,true)
if not valid then
if v.scroll then v.scroll.layout=nil end
return
end
v.typeset=q
end
local stack=v.stack
return v.typeset.layout,stack and stack.previous and stack.flip==v.wallTime
end

function Display.draw(ui,v,angle)
Display.beginText(ui)
if v.open or v.talk then personnel.pointer.register(v)end
if v.canvas then drawPage(ui,v,angle)
else personnel.yard.transition(ui,v,angle,drawPage)end
personnel.pointer.draw(ui,v)
end
Display.classicFont=font
Display.classicPortrait=portrait
return Display
end)()

return Interface
end
return{mode=Mode,controller=Controller,paperWall=PaperWall,liveView=LiveView,locale=Locale,figure=Figure,emblems=Emblems,markers=MapMarkers,display=display,gameplay=Gameplay,transit=Gameplay.transit,radio=Radio}
