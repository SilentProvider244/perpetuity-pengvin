local Extended=if type(vise)=="table" then require("inperpetuity_extended")else require("./inperpetuity_extended")
local cliModule=require
local modules=if type(vise)=="table" then require("inperpetuity_world")else cliModule("./inperpetuity_world")
local Figure=modules.figure
local Upgrades,Bodyguard=modules.gameplay.upgrades,modules.gameplay.bodyguard

local Optics=(function()
local binoculars=0x9B1C613C
local empty=string.rep("\0",16)
local function yes(value)
return value==true or value==1
end
local function validFov(value)
return type(value)=="number" and value>=1 and value<180
end
local base=150*math.tan(math.rad(12))
return function(call)
local item=buffer.create(16)
local previous,kind
local actor,sampled,raised,reach,fov,lens
return function(me,now)
if type(me)~="string" or#me~=16 or me==empty then actor=nil return false end
if actor==me and now>=sampled and now-sampled<(if kind then 40 else 75)then return raised,reach,fov,lens end
actor,sampled,raised,reach,fov,lens=me,now,false,nil,nil,nil
buffer.fill(item,0,0)
if not yes(call("WEAPON::GET_CURRENT_PED_WEAPON","h,buf,i32,b->b",me,item,0,false))then return false end
local hash=buffer.readu32(item,0)
if hash~=previous then
local complete=true
local function matches(native)
local result=call(native,"u32->b",hash)
if result==nil then complete=false end
return yes(result)
end
kind=nil
if hash~=0 then
if hash==binoculars or matches("WEAPON::_IS_WEAPON_BINOCULARS")then kind="binoculars"
elseif matches("WEAPON::_IS_WEAPON_CAMERA")then kind="camera"
elseif matches("WEAPON::_IS_WEAPON_SNIPER")then kind="sniper"
elseif matches("WEAPON::IS_WEAPON_RIFLE")then kind="rifle" end
end
previous=if kind or complete then hash else nil
end
if not kind then return false end
fov=call("CAMERA::GET_FINAL_RENDERED_CAM_FOV","->f32")
if not validFov(fov)then fov=call("CAMERA::GET_GAMEPLAY_CAM_FOV","->f32")end
if not validFov(fov)then fov=nil end
local zoom=fov~=nil and fov<35
if(kind=="rifle" or kind=="sniper")and not zoom then return false end
local first=yes(call("CAMERA::IS_FIRST_PERSON_AIM_CAM_ACTIVE","->b"))
local aiming=first or yes(call("CAMERA::IS_AIM_CAM_ACTIVE","->b"))
if kind=="rifle" then raised=first
elseif kind=="sniper" then raised=aiming
elseif kind=="camera" then raised=first or(aiming and zoom)
else raised=zoom or aiming end
if raised then
lens=hash
reach=if fov then math.clamp(math.floor(base/math.tan(math.rad(fov/2))+.5),150,300)else 150
end
return raised,reach,fov,lens
end
end
end)()

local Economy=(function()
return function(C,cfg)
local T={cap=1000000,familyCap=25000}
local function money(n)
return "$"..tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
end
function T.post(f,delta,why,player)
local before=f.funds
local ceiling=if player then T.cap else T.familyCap
f.funds=math.clamp(before+delta,0,math.max(before,ceiling))
if why and before~=f.funds then f.change=f.funds-before f.reason=why end
end
local function overhead(site)
return 5*math.floor(site.rate/20+.5)
end
local function bonus(b)
return if b.head.trait=="Resourceful" then 25 else 0
end
local function replacements(f,n)
return 20*math.min(n,math.max(0,36-f.men))+3*math.min(n*4,math.max(0,100-f.supply))
end
function T.income(f,b,site,amount,n)
if b.owner~=C.player then
local cost=n*overhead(site)+replacements(f,n)
T.post(f,amount+n*bonus(b)-cost)
end
f.men=math.min(36,f.men+n)
f.supply=math.min(100,f.supply+n*4)
end
function T.summary(w,t,budget)
local f=w.families[t.id]
local gross,cost,count=0,0,0
for i,b in ipairs(w.bases)do
local site=C.sites[i]
if b.owner==t.id and not b.vacantUntil and not b.tasks and not site.retired then
gross+=site.rate+bonus(b)
cost+=overhead(site)
count+=1
end
end
t.members=f.men t.supply=f.supply t.reserve=f.funds t.pressure=f.heat
t.siteCount=count t.fundsText=money(f.funds)
t.upkeep=if budget then budget.wages or 0 else cost+replacements(f,count)
t.rate=if budget then budget.net else gross-t.upkeep
if type(f.reason)=="string" and type(f.change)=="number" then
t.cashLabel=f.reason t.cashGain=f.change>0
t.cashChange=(if t.cashGain then "+" else "-")..money(math.abs(f.change))
end
end
function T.tier(f)
return if f.funds>=15000 then 3 elseif f.funds>=7500 then 2 elseif f.funds>=2500 then 1 else 0
end
function T.power(f)
return math.min(9,math.sqrt(math.max(0,f.funds)/T.familyCap)*9)
end
function T.raidCost(f)return 240+150*T.tier(f)end
function T.launch(w)
local a=w.war
if a.support~=nil then return end
local f=w.families[a.attacker]
a.support=T.tier(f)
T.post(f,-T.raidCost(f),if a.support==0 then "Raid" else "Raid and reinforcements")
end
function T.vehicle(w,id)
local f=w.families[id]
if not f or id==C.player or(f.carAt and w.t-f.carAt<cfg.payEvery)then return end
T.post(f,-45,"Site vehicle")
f.carAt=w.t
end
local jobs={Patrol="Patrol",Skirmish="Street clash",DriveBy="Drive-by",Ambush="Ambush",
Reprisal="Retaliation",Extortion="Collection",Deal="Delivery",Execution="Hit"}
function T.plan(w,e)
if not e.visiting or e.quiet or not jobs[e.kind]then return end
local funds=w.families[e.owner].funds
if e.kind=="DriveBy" and funds<280 then e.kind="Skirmish" e.party=4 end
if e.kind=="Patrol" or e.kind=="Reprisal" then
e.party=math.min(e.party,math.max(1,math.floor((funds-30)/25)))
end
end
function T.deploy(w,e,actors)
local label=jobs[e.kind]
if not actors or not label or not e.visiting or e.quiet or e.billed then return end
local own,other=0,0
for _,a in ipairs(actors)do
if a.civilian then continue end
if a.other then other+=1 else own+=1 end
end
if own==0 then return end
e.billed=true
if e.owner~=C.player then
local price=if e.kind=="DriveBy" then 280 elseif e.kind=="Deal" then 90 else 30+25*own
T.post(w.families[e.owner],-price,label)
end
if other>0 and e.rival and e.rival~=C.player then
T.post(w.families[e.rival],-30-25*other,"Street clash")
end
end
function T.complete(w,e)
if not e.billed or e.settled or e.owner==C.player then return end
e.settled=true
if e.kind=="Deal" then T.post(w.families[e.owner],185,"Deal closed")
elseif e.kind=="Extortion" then T.post(w.families[e.owner],120,"Protection money")end
end
return T
end
end)()

local FamilyView=(function()
return function(v,rect,line,dot,label,paragraph,headingFit,face,width,badge,colors,ink,panel,rule,white,body,muted,focusBlue,mint,red,gold,pink,lilac,officerPerk,management,locator)
local t=v.tree
local posts=t.posts
local n=#posts
local accent=colors[t.id]or mint
local small,normal,bold=face(20),face(23),face(31,2)
local hand,brush,large=face(27,3),face(31,3),face(44,3)
local function tag(s,x,y,w,c,f,align)
if width(s,f)>w then f=brush end
if width(s,f)>w then f=face(37,2)end
if width(s,f)>w then f=face(29,2)end
if width(s,f)>w then f=face(23,2)end
label(s,x,y,w,c,f,align)
return math.min(width(s,f),w)
end
local function stroke(x,y,w)
line(x-2,y,x+w+4,y-5,accent,5)
line(x+w*.4,y+3,x+w+14,y-6,accent,2)
dot(x-12,y+2,3,accent)
dot(x-20,y-2,1.8,accent)
end
local function dollars(value)
local digits=tostring(math.abs(value))
local first=digits:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if value<0 then "-$" else "$")..first
end
local function pair(y,title,value,c)
label(title,47,y,169,muted,if width(title,normal)<=169 then normal else face(26,2))
label(value,218,y-5,242,c,if width(value,bold)<=242 then bold else face(26,2),1)
end
stroke(47,193,tag(v.title,45,131,420,accent,large))
if t.crew then label(t.crewNote,47,212,415,body,small)
else label(t.stance or "Independent",47,212,416,body,normal)end
if not t.focus or n==0 then
paragraph((t.profile or ""):gsub("%s+/%s+"," / "),47,267,423,body,small,25,2)
label((t.siteCount or n).." sites    /    "..t.members.." members    /    "..t.supply.." supplies",47,343,417,body,small)
pair(389,"Turf wars",t.results,body)
local heat=math.clamp(t.pressure or 0,0,10)
pair(432,"Pressure",heat.."/10",if heat>=8 then red else gold)
end
local y=if t.focus and n>0 then 326 else 503
label("Reserves",47,y,159,muted,normal)
tag(t.fundsText or dollars(t.reserve),201,y-11,259,white,brush,1)
local rate=t.rate or 0
pair(y+51,"Net per cycle",(if rate>0 then "+" else "")..dollars(rate),if rate<0 then red elseif rate>0 then mint else body)
pair(y+96,"Upkeep",dollars(t.upkeep or 0),body)
label("Last transaction",47,y+160,411,muted,small)
if t.cashLabel and t.cashChange then
local w=math.min(157,width(t.cashChange,bold)+4)
paragraph(t.cashLabel,47,y+196,400-w,body,small,24,2)
label(t.cashChange,460-w,y+192,w,if t.cashGain then mint else red,bold,1)
else label("No transactions yet",47,y+196,405,body,small)end

if n==0 then
tag(if t.crew then "No assignments" else "No sites held",615,313,744,white,large)
paragraph(if t.crew then "Take a site to put a crew member in charge." else "Officers appear here when this family holds a site.",
616,398,670,muted,normal,30,3)
return
end
if not t.focus then
local op=t.operation
if not op then return end
if locator then
local zoom=1.38
local project=locator(964,153,446,556,zoom)
local dense=n>8
local u,z
for _,pin in ipairs(t.pins)do
local px,py=project(pin)
if pin.id==op.id then u,z=px,py
else
local dx,dy=pin.dx*zoom,pin.dy*zoom
if dx^2+dy^2>25 then
line(px,py,px+dx,py+dy,accent,1.4)
dot(px,py,2,white)
end
dot(px+dx,py+dy,if dense then 5.8 else 8,ink)
dot(px+dx,py+dy,if dense then 4.3 else 6,accent)
end
end
if u then
local radius=if dense then 11 else 15
dot(u,z,radius,ink)
dot(u,z,radius-1.5,white)
dot(u,z,radius-4,ink)
dot(u,z,radius-6,accent)
if not dense then
for _,s in ipairs({-1,1})do
line(u+s*16,z,u+s*20,z,white,2)
line(u,z+s*16,u,z+s*20,white,2)
end
end
end
end
local danger=op.kind=="War" or op.kind=="Planned"
local state=if danger then red elseif op.kind=="Takeover" or op.kind=="Objectives" then gold else accent
local status=if op.status~="" then op.status else "Operating"
if op.timing then status..="   /   "..op.timing end
label(op.index.." / "..n,547,191,144,muted,hand)
label(op.distance,758,193,181,body,normal,1)
stroke(546,311,tag(op.site,546,250,398,white,large))
local note=op.store or op.origin
if note then label(note,547,327,394,muted,small)end
paragraph(status,547,379,391,state,if width(status,hand)<=391 then hand else face(26,2),31,2)
paragraph(op.leader,547,456,395,body,face(26),31,3)
label("Income per cycle",547,562,213,muted,small)
label(dollars(op.rate),761,558,182,mint,bold,1)
if op.warning then paragraph(op.warning,547,638,396,red,small,24,4)end
return
end

local selected=math.clamp(t.selected or 1,1,n)
local chosen=posts[selected]
local function candidate(i,x,y,active)
local p=posts[i]
if not p then return end
local name=if p.due then "Vacant" else p.name
if active then
dot(x-19,y+28,6,accent)
dot(x-26,y+32,2.8,accent)
dot(x-14,y+21,2,accent)
end
local run=tag(name,x,y,if active then 439 else 354,if active then white else muted,if active then large else brush)
if active then stroke(x,y+60,run)end
end
candidate(selected-1,646,232,false)
candidate(selected,548,371,true)
candidate(selected+1,631,565,false)
label(selected.." / "..n,555,454,155,muted,hand)
local kind,activity
if not chosen.unknown then
if chosen.down then kind,activity="Down","Down"
elseif chosen.war then kind,activity="War","Turf war"
elseif chosen.planned then kind,activity="Planned","Raid tip"
elseif chosen.job then kind,activity="Contract","Contract" end
end
tag(chosen.role,1026,158,373,accent,large)
if chosen.unknown then
paragraph(if chosen.sought then "Ask a family member for a lead." else "Location unknown. Seek a lead.",
1026,227,378,if chosen.sought then pink else muted,normal,28,3)
else
label(chosen.site,1026,228,377,body,normal)
if activity then
badge(kind,1039,293,11)
label(activity,1065,280,223,if kind=="War" or kind=="Planned" then red else gold,small)
elseif not t.crew and chosen.role=="Enforcer" and(t.lieutenants or 0)>1 and selected>2+t.lieutenants then
local lead=posts[3+(selected-3)%t.lieutenants]
if lead and not lead.due and lead.role=="Lieutenant" then
label("Under "..lead.name,1026,280,269,muted,small)
end
end
if t.pinned then label("Pinned",1296,280,109,pink,small,1)end
end
local m=v.memory
label(t.trait,1026,355,379,white,bold)
label(t.grudge,1026,401,270,body,small)
if m and m.rival then label("Rival",1315,401,89,gold,small,1)end
local perk=t.temper and(if t.crew then management else officerPerk)[t.temper]
local top=if perk then paragraph(perk,1026,451,378,body,small,24,2)+12 else 451
top=paragraph(t.history or "",1026,top,378,muted,small,24,3)+13
if m and not chosen.unknown and not chosen.due then
local story=(m.arc~=m.trait and m.arc)or m.latest or m.change or m.turn or m.first
if story then top=paragraph(story,1026,top,378,body,small,24,3)+10 end
if m.bond then paragraph(m.detail or m.bond,1026,top,378,lilac,small,24,math.floor((778-top)/24))end
end
end
end)()

local World=(function()
local Catalog={
player="Crew",
nameRanges={15,25,40,60},
nameSizes={70,80,90,100,110,120,130},
nameHeights={-20,-10,0,10,20,30,40,50,60},
members={
["0x99AAB817C549B47E"]="Polilla",-- g_m_m_polillanegra_01
["0xA7612A347C55134D"]="Polilla",-- g_m_m_polillanegra_02
["0xDB2B16EA614DF668"]="PTT",-- g_m_m_fap_00
["0x7BF0A84891A9A1CD"]="PTT",
["0x304BA43AF11FFCD4"]="PTT",
["0xCD6D751BA0862BF7"]="PTT",
},
rivals={"S4S","M7","Kingfishers","FinalChapter","Kolt","Polilla","PTT","Guardia","Independent"},
groups={
Vacant={label="Vacant"},
S4S={
label="San4San",profile="S4S    /    Haitian street gang    /    La Perle",
models={
"0xAC15C475079DB8C2",-- g_m_m_san4san_ldr_00  -- vise-validate: model-hash
"0xB878414F80DF5B42",-- g_m_m_san4san_grd_00  -- vise-validate: model-hash
"0xBC50B64D025B33B9",-- g_m_m_san4san_00  -- vise-validate: model-hash
"0x9F0F8592F1316C90",-- g_m_m_san4san_cooks_00  -- vise-validate: model-hash
},
first={
"Jean","Andre","Kervens","Wesley","Fabrice","Yves","Rony","Wilner",
"Frantz","Marcel","Jocelyn","Jude","Mickael","Stevens","Jimmy","Edner",
"David","Emmanuel","Anthony","Michel","Wilson","Junior","Mackenson","Dany",
"Ricardo","Chris","Carl","Fritz","Jean-Luc","Patrick","Marlon","Luckner",
"Samuel","James","Wyclef","Lionel","Noah","Jeff","Jeremie","Maxime",
},
last={
"Pierre","Jean","Louis","Joseph","Charles","Baptiste","Michel","Etienne",
"Augustin","Francois","Jacques","Laurent","Desir","Saintil","Philippe","Toussaint",
"Alexis","Jean-Baptiste","Paul","Bonhomme","Pierre-Louis","Guillaume","Noel","Antoine",
"Dumont","Dorsainvil","Theodore","Jean-Pierre","Denis","Voltaire","Delva","Lafleur",
"Belizaire","Casseus","Chery","Moise","Celestin","Fleurant","Edouard","Dorvil",
},
},
M7={
label="M7",profile="Salvadoran street gang    /    Hamlet",
models={
"0x3A9068264B217056",-- g_m_m_m7mara_ldr_00  -- vise-validate: model-hash
"0x6EE1534010E24B98",-- g_m_m_m7mara_grd_00  -- vise-validate: model-hash
"0x738D7DEA1347CCC9",-- g_m_m_m7mara_00  -- vise-validate: model-hash
"0x704825B738D59AD6",-- g_m_m_m7mara_01  -- vise-validate: model-hash
},
first={
"Javier","Mateo","Cristian","Luis","Adrian","Andres","Jorge","Nicolas",
"Sebastian","Marco","Enrique","Hector","Raul","Emilio","Julian","Diego",
"Alejandro","Kevin","Fabian","Ruben","Manuel","Esteban","Daniel","Angel",
"Eduardo","Rafael","Josue","Victor","Oscar","Pablo","Ricardo","Miguel",
"Gabriel","David","Santiago","Roberto","Carlos","Ivan","Fernando","Tomas",
},
last={
"Rivera","Mendoza","Vargas","Ramos","Delgado","Cabrera","Ruiz","Medina",
"Navarro","Ortiz","Cruz","Serrano","Guzman","Morales","Silva","Castillo",
"Velasquez","Vega","Figueroa","Rojas","Acosta","Rosales","Torres","Campos",
"Herrera","Gomez","Soto","Jimenez","Padilla","Salazar","Pena","Santana",
"Flores","Molina","Paredes","Ponce","Estrada","Solis","Garcia","Reyes",
},
},
Kingfishers={
label="Kingfishers",profile="Smuggling gang    /    Grassrivers",
models={
"0x259B29E87849AFEE",-- g_m_m_kingfishers_ldr_00  -- vise-validate: model-hash
"0x9BF5447492AEEFE2",-- g_m_m_kingfishers_grd_00  -- vise-validate: model-hash
"0xC6781EFA67D2DAE7",-- g_m_m_kingfishers_00  -- vise-validate: model-hash
},
first={
"Levi","Clay","Wayne","Elliott","Blake","Luke","Austin","Malcolm",
"Brandon","Travis","Hugo","Jared","Seth","Isaac","Emmett","Evan",
"Walker","Leo","Omar","Rhett","Calvin","Jesse","Shane","Dylan",
},
last={
"Holland","Mercer","Miller","Landry","Dunn","King","Foster","Santos",
"Ford","Calhoun","Whitaker","Campbell","Moss","Pierce","Conrad","Parker",
"Bishop","Mack","Porter","Aguilar","Baxter","Holmes","Roy","Sawyer",
},
},
FinalChapter={
label="Final Chapter",profile="Motorcycle club    /    Ambrosia",
models={
"0x82CE64EDB982F29B",-- g_m_m_finalchapter_ldr_00  -- vise-validate: model-hash
"0x760B47539CCB62EF",-- g_m_m_finalchapter_grd_00  -- vise-validate: model-hash
"0xF409F72CEE49EDE6",-- g_m_m_finalchapter_00  -- vise-validate: model-hash
},
first={
"Cole","Logan","Bryce","Dean","Tyler","Aaron","Jace","Connor",
"Gavin","Russell","Alex","Trevor","Ethan","Max","Kyle","Derrick",
"Brady","Brian","Jackson","Cody","Jonah","Zachary","Roman","Brent",
},
last={
"Hale","Vance","Hendrix","Larson","Hayden","Ramsey","Reed","Ward",
"Steele","Graham","Higgins","Knox","Nolan","Burke","Murphy","Walsh",
"Oliver","Reeves","Fletcher","Bradley","Carver","Edwards","Ortiz","Lane",
},
},
Kolt={
label="Kolt & Associates",profile="Criminal clan    /    Port Gellhorn",
models={
"0x28A737E2064ED4DC",-- g_m_m_koltandassoc_ldr_00  -- vise-validate: model-hash
"0x575AB5E9B00466E4",-- g_m_m_koltandassoc_grd_00  -- vise-validate: model-hash
"0xBC9FF63ECE77DB3C",-- g_m_m_koltandassoc_00  -- vise-validate: model-hash
},
first={"Grant","Eli","Raymond","Wesley","Craig","Thomas","Victor","Oscar","Ryan","Ben","Aaron","Everett","Louis","Blake","Warren","Mason","Leo","Connor","Everett","Sean"},
last={"Roth","Keane","Weiss","Lang","Kingston","Hoffman","Decker","West","Boyd","Logan","Clay","Bell","Greer","Morales","Grant","Fields","Klein","Archer","Walsh","Dunn"},
},
Polilla={
label="La Polilla Negra",profile="Colombian cartel    /    Mariana County",
models={
"0x7905F33CCFC2E4E3",-- g_m_m_polillanegra_ldr_00  -- vise-validate: model-hash
"0xE3A74C7B8720055E",-- g_m_m_polillanegra_grd_00  -- vise-validate: model-hash
"0xB71CA950F8EADFE5",-- g_m_m_polillanegra_00  -- vise-validate: model-hash
},
first={"Daniel","Joaquin","Luis","Nicolas","Jose","Mario","Orlando","Rafael","Kevin","Andres","Edgar","Axel","Saul","Julio","Emmanuel","Hugo","Mateo","Oscar","Abel","David"},
last={"Vega","Diaz","Cruz","Navarro","Flores","Ruiz","Paz","Vasquez","Molina","Mejia","Ortiz","Montes","Santos","Salas","Franco","Reyes","Vera","Bravo","Soto","Solis"},
},
PTT={
label="PTT Youngin$",profile="Street gang    /    Southside",
models={
"0x724ABB11BF7F968F",-- g_m_m_cashcity_00  -- vise-validate: model-hash
"0x206AF37D527CB3E0",-- g_m_m_fap_01  -- vise-validate: model-hash
"0x344FA2B9A6AEA164",-- g_m_m_fap_02  -- vise-validate: model-hash
},
first={"Micah","Terrence","Bryce","Trey","Darnell","Terrell","Roman","Isaiah","Elijah","DeAndre","Chris","Corey","Tyler","Darius","Caleb","Tyrell","Camden","Sean","Malcolm","Jay"},
last={"Banks","Wilson","Jones","Reed","Williams","Ellis","Parker","Gaines","Barnes","Lawson","Taylor","Robinson","Young","Pierre","Wallace","Blake","Davis","Grant","Brown","Brooks"},
},
Guardia={
label="Guardia Brothers",profile="Cuban mob    /    Little Cuba and Balsero",
models={
"0xAD1E45F84BBCB6C0",-- g_m_m_guardia_ldr_00  -- vise-validate: model-hash
"0x47A40FB31D871395",-- g_m_m_guardia_grd_00  -- vise-validate: model-hash
"0x3A978560BD62CDE3",-- g_m_m_guardia_00  -- vise-validate: model-hash
},
first={"Ivan","Emilio","Ruben","Joel","Carlos","Diego","Fernando","Juan","Sebastian","Luca","Mario","Mateo","Jose","Gael","Eric","Martin","Cristian","Alex","Daniel","Xavier"},
last={"Ortiz","Salazar","Velez","Morales","Torres","Estrada","Ruiz","Castro","Pacheco","Delgado","Andrade","Correa","Martinez","Suarez","Ayala","Aguirre","Campos","Arias","Blanco","Rivas"},
},
Independent={
label="Other Criminals",profile="Unaffiliated crews across Leonida",
models={
"0xE530E201D561E896",-- g_m_m_cmp_ccart_00  -- vise-validate: model-hash
"0x0E84B9588F32D6CF",-- g_m_m_cmp_chop_grd_00  -- vise-validate: model-hash
"0x8B26CEBE69D22564",-- g_m_m_cmp_indwg_00  -- vise-validate: model-hash
},
first={"Ari","Ben","Kai","Ruben","RJ","Tom","Isaac","Alex","Luca","Caleb","Dean","Daniel","Felix","Damon","Kenny","Hector","Ian","Jordan","Brian","Vic"},
last={"Patel","Hart","Rivers","Park","Brooks","Shaffer","White","Cruz","Ali","Wu","Tran","Chen","Smith","Adams","Myers","Castro","Reed","Jones","Connor","Hall"},
},
Crew={
label="Your crew",profile="Your operation network",
models={
"0xF469F100A0C99134",-- a_m_x_aa_criminalcity_casual_mixed_mid_00  -- vise-validate: model-hash
"0x2D0764B63AE0CB7E",-- a_m_y_aa_streetwear_casual_mixed_mid_00  -- vise-validate: model-hash
"0xCB497456903293DE",-- a_m_x_aa_hiphop_casual_mixed_mid_00  -- vise-validate: model-hash
"0xBE87B459DB325423",-- a_m_y_aa_criminalinnercity_casual_mixed_low_00  -- vise-validate: model-hash
"0x7C560DE7DD8B77C6",-- a_m_x_aa_streetartist_casual_mixed_mid_00  -- vise-validate: model-hash
"0xF1B508C8730603AF",-- a_m_y_aa_skatewear_casual_mixed_mid_00  -- vise-validate: model-hash
"0xBDA922EA28C10A17",-- a_m_x_aa_criminalcitycrime_casual_mixed_mid_00  -- vise-validate: model-hash
},
legacy={
"0x4C526F3BBA2D8444",-- s_m_x_privatesecuritybodyguard_00  -- vise-validate: model-hash
"0x416BE529F9324D33",-- s_m_x_aa_privatesecurityhigh_00  -- vise-validate: model-hash
"0xB6652B39F971B7F6",-- s_m_x_di_privatesecurity_00  -- vise-validate: model-hash
},
first={
"Nick","Jamal","Leo","Rico","Kai","Ben","Marco","Marcus",
"Micah","Felix","Reggie","Josh","Ryan","Sean","Tony","Drew",
"Jae","Russ","Joel","Liam","Caleb","Nate","Eli","Owen",
},
last={
"Reyes","Bennett","Wallace","Clark","Grant","Lam","Patel","Morgan",
"Lin","Baker","Diaz","Payne","Silva","Nguyen","Rogers","Lopez",
"Park","Chen","Glover","Freeman","Martin","Velez","Perry","Frank",
},
},
},
siteCount=38,
sites={
{label="Casa Guardia",compound=0x2163727E,x=-1127.6,y=389.3,z=8,owner="Guardia",rate=95},-- /place/casa-guardia | elevation reference 8m away
{label="Cigar Import Front",compound=0x61D8ECE9,storefront="Palmis Liquor",x=-1065,y=1258.8,z=6,owner="Independent",rate=75},-- /place/cigar-import-front | elevation reference 8m away
{label="Illegal Sneaker Trade",compound=0x8D415898,x=-995.6,y=1490.6,z=5.5,owner="S4S",rate=110},-- /place/illegal-sneaker-trade | elevation reference 6m away
{label="JanJak's Garage",compound=0x0199CF00,x=-1263.9,y=1202.3,z=5.5,owner="S4S",rate=90},-- /place/janjaks-garage | elevation reference 7m away
{label="Kamar Devon Community Center",compound=0xCBC14F15,x=-1680.6,y=-1968.8,z=13.6,owner="PTT",rate=125},-- /place/kamar-devon-community-center | elevation reference 18m away
{label="La Perle Trap House",compound=0x67370147,x=-783.2,y=1707.5,z=4.8,owner="S4S",rate=105},-- /place/la-perle-trap-house | elevation reference 4m away
{label="Leonida Carrier Warehouse",compound=0x5FE3C3EA,x=-2341.3,y=692.8,z=4.5,owner="Independent",rate=85},-- /place/leonida-carrier-warehouse | elevation reference 6m away
{label="Parlor Apartments",compound=0x0C5EAB74,x=-1333.2,y=699.4,z=4,owner="S4S",rate=120},-- /place/parlor-apartments | elevation reference 7m away
{label="Saber Shipping Facility",compound=0xAE6567C4,x=-1537,y=579.3,z=4.4,owner="Guardia",rate=100},-- /place/saber-shipping-facility | elevation reference 28m away
{label="Saber Shipping Yard",compound=0xF7CAB3C1,x=-1417.7,y=181.4,z=3.5,owner="Guardia",rate=80},-- /place/saber-shipping-yard | elevation reference 6m away
{label="Slator Towing Inc",compound=0x28173BC2,x=-1426.6,y=-1343.4,z=4.9,owner="Independent",rate=115},-- /place/slator-towing-inc | elevation reference 2m away
{label="Sound4Sound Studio",compound=0xAE66D898,x=-390,y=1920.5,z=3.6,owner="S4S",rate=95},-- /place/sound4sound-studio | elevation reference 20m away
{label="Southside Trap House",compound=0x889F3695,x=-1713.2,y=-2158.6,z=7.5,owner="PTT",rate=75},-- /place/southside-trap-house | elevation reference 7m away
{label="Backroom Weed Front",retired=true,x=-6330.2,y=3286.8,z=5.8,owner="Independent",rate=110},-- /place/backroom-weed-front | elevation reference 6m away
{label="Brooks Boatworks",compound=0x8D5605C5,x=-6548,y=4338.2,z=3.5,owner="Kolt",rate=90},-- /place/brooks-boatworks | elevation reference 49m away
{label="June Warehouse",compound=0xE0937F4B,x=-6492.8,y=3557.9,z=4.3,owner="Kolt",rate=125},-- /place/june-warehouse | elevation reference 7m away
{label="Kingpin Bowling",compound=0xAB25EE93,x=-6380.4,y=3215.5,z=4.2,owner="Kolt",rate=105},-- /place/kingpin-bowling | elevation reference 8m away
{label="La Cascara Motel",compound=0xD07A0139,x=-6853.4,y=3958.9,z=5.7,owner="Kolt",rate=85},-- /place/la-cascara-motel | elevation reference 10m away
{label="Stash House",compound=0x4A01380E,x=-6355.4,y=4324.6,z=13.3,owner="Kolt",rate=120},-- /place/stash-house | elevation reference 5m away
{label="Fishing Shacks",compound=0x2E7A0F25,x=-4497.9,y=-4433.2,z=4.4,owner="Kingfishers",rate=100},-- /place/fishing-shacks | named venue 7m away
{label="Manatee Motel",compound=0x0043448F,x=-3008.1,y=-4114.9,z=3,owner="Kingfishers",rate=80},-- /place/manatee-hotel | elevation reference 9m away
{label="Mill Station Radar Base",compound=0xC6168629,x=-4941.5,y=-2545.4,z=3,owner="Independent",rate=115},-- /place/mill-station-radar-base | elevation reference 10m away
{label="Sunrise RV Park",compound=0x96C8A5C5,x=-3473.7,y=-4487.4,z=3,owner="Kingfishers",rate=95},-- /place/sunrise-rv-park | elevation reference 9m away
{label="Chatfield Storage & Logistics",compound=0xC41C3DEF,x=124.9,y=359.2,z=7.5,owner="Independent",rate=75},-- /place/chatfield-storage-and-logistics | elevation reference 19m away
{label="Ocean Beach Lab",compound=0x865FF13B,x=1814,y=602.5,z=4.5,owner="Independent",rate=110},-- /place/ocean-beach-lab | elevation reference 10m away
{label="Vespucci Mansion",compound=0x4058221E,x=495.5,y=1212.7,z=3,owner="Independent",rate=90},-- /place/vespucci-mansion | elevation reference 6m away
{label="Biker Hideout",compound=0x1DFA8E0E,x=-2012.4,y=3915.4,z=25.8,owner="FinalChapter",rate=125},-- /place/biker-hideout | elevation reference 9m away
{label="Farm Fix Meth Lab",compound=0x43CBEA22,x=-1196.8,y=3721.2,z=35.4,owner="FinalChapter",rate=105},-- /place/fam-fix-meth-lab | elevation reference 8m away
{label="Hog Stars Garage",compound=0x9571600D,x=-2763.5,y=4062.6,z=23.6,owner="FinalChapter",rate=85},-- /place/hog-stars-garage | elevation reference 8m away
{label="Irons Building Supply",compound=0x7BDF2CA6,x=-3017.3,y=3963.1,z=25.4,owner="FinalChapter",rate=120},-- /place/irons-building-supply | elevation reference 6m away
{label="Exotic Animals Front",compound=0x02FF4AE9,x=-2453.3,y=-5979.6,z=4.4,owner="Independent",rate=100},-- /place/exotic-animals-front | elevation reference 7m away
{label="Palmer Fishing Warehouse",compound=0xDFBBA237,x=-5349.1,y=-3135.2,z=5.5,owner="Polilla",rate=80},-- /place/palmer-fishing-warehouse | elevation reference 16m away
{label="Nova Auto Junkyard",compound=0x8E304CE4,x=-2473.7,y=-3406.7,z=9.3,owner="M7",rate=115},-- /place/nova-auto-junkyard | elevation reference 11m away
{label="Weed Grow",compound=0x2C2805FA,x=-1356,y=7112.8,z=32.3,owner="M7",rate=95},-- /place/weed-grow | elevation reference 96m away
{label="Watson Bay Safehouse",compound=0x70E97B95,x=-4569.8,y=-2935.7,z=0,owner="Polilla",rate=75},-- /place/watson-bay-safehouse | elevation reference 12m away
{label="Industrial Weed Grow",compound=0x4B3CABC3,x=-5334,y=-1167.1,z=41.5,owner="Independent",rate=110},-- /place/industrial-weed-grow | elevation reference 355m away
{label="Gas Station Meth Front",compound=0x7C52E132,x=-3375,y=2821.6,z=12.8,owner="Independent",rate=90},-- /place/gas-station-meth-front | elevation reference 7m away
{label="Carter Mining Boathouse",compound=0xD8E66F3B,x=-3886.3,y=8594.9,z=6.2,owner="Independent",rate=125},-- /place/carter-mining-boathouse | elevation reference 12m away
{label="Walker Farm",compound=0xE1BE0096,x=-4709.6,y=4151.1,z=43.8,owner="Independent",rate=105},-- /place/walker-farm | elevation reference 31m away
},
}

Catalog.women={
S4S={"0x339426C6C267F239"},-- g_f_m_san4san_00
Guardia={"0xD507B1E6ED90A635"},-- g_f_m_guardia_00
Kolt={"0x31409CE62C250BDE"},-- g_f_m_koltandassoc_00
M7={"0xE0C62E31266A361A"},-- g_f_m_m7mara_00
FinalChapter={"0x1FBF3726A9B86031"},-- g_f_m_finalchapter_00
Kingfishers={"0xE04258F0C2377648"},-- g_f_m_kingfishers_00
Polilla={"0x9739BBF778300C33"},-- g_f_m_polillanegra_00
PTT={"0xBD770653856867A6","0x2565FF1B35C166F7"},-- cashcity and fap
Independent={
"0x177DF0988D6088B1",-- cmp_bowl_f_00  -- vise-validate: model-hash
"0xE3DA5522A9365C52",-- cmp_seed_f_00  -- vise-validate: model-hash
"0x7DEDF9D2224F94BC",-- ie_flrob_f_00  -- vise-validate: model-hash
},
Crew={
"0x3BB7CAE8B80323BC",-- a_f_x_aa_criminalcity_mixed_mixed_mid_00  -- vise-validate: model-hash
"0xDA38B803052ADE88",-- a_f_y_aa_streetwear_casual_mixed_mid_00  -- vise-validate: model-hash
"0x09BA59DF13C72376",-- a_f_y_aa_hiphop_casual_mixed_mid_00  -- vise-validate: model-hash
},
}
local women={}
for owner,pool in pairs(Catalog.women)do
local g=Catalog.groups[owner]
for _,id in ipairs(pool)do
women[id:upper()]=id
table.insert(g.models,id)
if owner~=Catalog.player and owner~="Independent" then Catalog.members[id]=owner end
end
end
function Catalog.womanModel(model)
if type(model)=="string" then return women[model:upper()]end
return nil
end
function Catalog.isWoman(p)
return p.female==true or Catalog.womanModel(p.look or p.guardModel)~=nil
end
function Catalog.pickWoman(owner,seed)
local pool=Catalog.women[owner]
if not pool then return end
local n=bit32.bxor(math.floor(seed),0x72AB31)*48271%2147483647
n=bit32.bxor(n,bit32.rshift(n,13))*48271%2147483647
if n%3==0 then return pool[1+math.floor(n/3)%#pool]end
return nil
end
return Catalog
end)()

local Districts=(function()
local places={
{label="247 Gas - West Kalaga",x=-4049.1,y=7184.3,z=65.6,radius=115},
{label="Redshaw's Gasoline",x=-3155.3,y=6972.4,z=139.8,radius=95},
{label="Lennie's Diner",x=-5173.8,y=6900.4,z=39,radius=105},
{label="Globe Oil Gas - Grayson",x=-5765.9,y=6619.7,z=16.1,radius=90},
{label="Trotman's Supermarket",x=-1124.6,y=6470.7,z=31.7,radius=100},
{label="One-Eyed Willie's Auto Shop",x=-1850.2,y=5649.4,z=28.7,radius=105},
{label="Paradise Wines Vineyard Bar",x=-3351.4,y=5342,z=45,radius=120},
{label="Thrillbilly Mud Club Drinks Tent",x=-3776.5,y=4914.1,z=19,radius=120},
{label="Ambrosia Raceway Park",x=-2978.9,y=4638.7,z=25.7,radius=120},
{label="Wine Stand",x=-5744.9,y=4245.6,z=25.9,radius=95},
{label="Arrow Gas - Waning Sands",x=-321.3,y=4232.3,z=6,radius=105},
{label="Ambrosia Farms",x=-3757,y=4214.1,z=48.8,radius=130},
{label="Frontier Mini Golf",x=-278.3,y=3736.3,z=8.6,radius=100},
{label="Port Gellhorn Motel",x=-5362.8,y=3483.1,z=67.3,radius=90},
{label="Arrow Gas - Belville",x=-781.3,y=2837.6,z=8.3,radius=100},
{label="Cellerica Center",x=-1294.6,y=2700,z=11.2,radius=105},
{label="Raceway Garage",x=-6786.2,y=2331.2,z=18.8,radius=110},
{label="Pay 'n' Spray - Washington Beach",x=1488.3,y=2146.1,z=5.5,radius=90},
{label="Y Hotel Outdoor Bar",x=2061.3,y=1608.3,z=4.7,radius=90},
{label="Swampy Sal's Safari",x=-3303.3,y=1402.7,z=4.7,radius=125},
{label="Mamma Cita's Cafe - Ocean Beach",x=1682.6,y=1343.9,z=3.1,radius=95},
{label="RON Car Wash - Balsero",x=-2032.1,y=1146.6,z=6.4,radius=95},
{label="Xero Food Mart - South Kelly County",x=-5332.2,y=1097.7,z=57.5,radius=85},
{label="Elena's Fruit Market",x=-2883.3,y=758.7,z=3.7,radius=105},
{label="King Gator Adventure Golf",x=-3880.6,y=705.8,z=5.1,radius=125},
{label="Galina Opera House",x=-491.7,y=700.7,z=4.2,radius=95},
{label="Harrison Harbor",x=1322.3,y=301,z=3.9,radius=85},
{label="Coffee Bandstand",x=-6975.5,y=276.4,z=13.6,radius=85},
{label="Marbles - West Vice-Dale County",x=-4411.6,y=241.3,z=11.2,radius=125},
{label="RON Car Wash - Salton",x=-1984.7,y=198.3,z=3.3,radius=95},
{label="Knick Knack Paddle Shack",x=-268.7,y=-49.3,z=3,radius=95},
{label="Romeo Cole Beachside Bar",x=2015,y=-54.4,z=2.8,radius=90},
{label="Wyman's Auto Salvage",x=-5982.3,y=-177.1,z=3.6,radius=115},
{label="Shady Grove Mall",x=-791.7,y=-253.3,z=3,radius=100},
{label="Hickston Haul",x=-4273.3,y=-353,z=12.3,radius=120},
{label="Willie's Service Center",x=-1425.1,y=-550.4,z=3.4,radius=95},
{label="Sunrise Motel",x=-947.4,y=-930.3,z=3.2,radius=95},
{label="South Shore Tower",x=-654,y=-1290.4,z=2.8,radius=95},
{label="Brodies Snack Bar - Catalan Key",x=43.5,y=-1659,z=7.1,radius=95},
{label="Aqua Stadium",x=597.2,y=-1856.6,z=2.3,radius=120},
{label="Vice City Hall",x=-971.5,y=-2165.6,z=3.7,radius=110},
{label="Pelican Valley Center",x=-3815.3,y=-2650.4,z=14,radius=95},
{label="Leonida Truck Stop",x=-3271.6,y=-2961.4,z=8.8,radius=110},
{label="Paradise RV Park",x=-4043.7,y=-3123.8,z=7.5,radius=95},
{label="Randy's Big Gas Mart",x=-4849.5,y=-3373.8,z=4.1,radius=90},
{label="Grassrivers Cafe & Deli",x=-2667.2,y=-4724.9,z=3,radius=90},
{label="The Rusty Anchor Outdoor Bar",x=-2258.6,y=-5264.9,z=4.3,radius=90},
{label="Jeb's Snack Bar",x=-2028,y=-5644.8,z=3.7,radius=95},
{label="The Wonder Whale Picnic Area",x=-2907.2,y=-6384.2,z=3.8,radius=90},
{label="Xero Gas - Southwind",x=-6393.8,y=-6403.9,z=3.2,radius=85},
}
for _,venue in ipairs(places)do venue.radius*=1.5 end
return places
end)()

local Tips=(function()
return{
"Five dollars of gas buys a remarkably long wait for change.",
"The price at Redshaw's prompted a request to speak to Redshaw.",
"Lennie's will keep a cup full long after the conversation has run out.",
"A driver from Grayson owes a little money and an explanation for the mileage.",
"Someone has gone into Trotman's with a grocery list in two handwritings.",
"Willie promised ten minutes. I understand that was some time ago.",
"The vineyard owes a refund on a case that improved very little with age.",
"They came to collect a wager. The color of the winning truck is in dispute.",
"There is a small fortune riding on a lap time taken with a wristwatch.",
"A bottle is on hold until somebody remembers the year of the wedding.",
"A ride is due at Arrow. The driver was told only to look for sand.",
"Someone at the farm is counting a delivery for the third time.",
"Two adults have asked for a ruling on a very short putt.",
"A guest in Gellhorn is waiting for the return of a surprisingly large deposit.",
"An old acquaintance buys gas in Belville on the company card. Lunch, too.",
"Both parties agreed on Cellerica. Each expects the other to speak first.",
"The garage is fitting a part with a more respectable history than the car.",
"They are waiting for a shade of blue a witness might call green.",
"One drink went on a room bill. The hotel would now like a room number.",
"A refund was requested at Sal's. Apparently the wildlife was too far away.",
"Mamma Cita's is a good place to wait for an apology over coffee.",
"They've paid for a second wash. A little of the old lettering still shows.",
"A winning ticket from Xero is being checked by several interested parties.",
"Elena has been asked to put aside a crate until the buyer finds a car.",
"The loser at King Gator is supposed to pay up in person.",
"An admirer of the opera has promised the same two tickets to three people.",
"A boat is due in. Its owner has given the harbor a rather generous estimate.",
"The invitation for coffee at the bandstand left out the hour.",
"The receipt says Marbles. Whoever signed it has agreed to come and explain.",
"At Salton the wash is quick. Getting a dent acknowledged takes a little longer.",
"One paddle went missing. The owner would like the matter settled on dry land.",
"A stranger at Romeo Cole offered to settle an old tab. It runs to four pages.",
"Wyman's may have the other half of a very expensive car.",
"A shopping bag is changing hands at Shady Grove. The buyer wants a receipt.",
"A pickup at Hickston Haul is already two lunches late.",
"Willie's has offered to show them exactly what a diagnostic fee buys.",
"Two guests are due to check out of Sunrise under the same name.",
"A delivery for South Shore Tower requires a signature nobody will volunteer.",
"The lunch order at Brodies was placed one sandwich at a time.",
"Somebody at Aqua Stadium has a spare ticket and a high opinion of it.",
"City Hall has promised a decision by the close of somebody's business day.",
"The invitation said Pelican Valley Center. The host is still giving directions.",
"Try the tree line first. A man can watch the trucks for hours from a little shade.",
"A space at Paradise is paid for. The RV is still a matter of negotiation.",
"A debt at Randy's is due when the shift ends. Interest is payable in cash.",
"A regular at the deli is due to return a borrowed car over lunch.",
"At the Rusty Anchor, an offer of one last round has been renewed twice.",
"Jeb's has agreed to make change for a bill of questionable parentage.",
"Someone volunteered to bring ice to the picnic. The matter is growing urgent.",
"A Southwind driver is bringing a gas can and, one hopes, the right fuel.",
}
end)()

local Venues=(function()
return{
{label="Robinsons Bakery",x=-300.2,y=2298.9,z=3.5,radius=150,limit=44,
tip="The baker once put my name on a cake and asked how many people knew.",area="city",poi=630},
{label="RON Car Wash - Bayside",x=-56.4,y=1933.8,z=3.1,radius=155,limit=42,
tip="A second wash costs less than explaining where the first lot of mud came from.",area="city",poi=637},
{label="Pronto Art",x=-316.7,y=1667.3,z=3,radius=135,limit=38,
tip="I had my portrait done here in ten minutes and have spent years growing into it.",area="city",poi=2337},
{label="Status Auto Imports",x=-587.6,y=1457,z=5,radius=140,limit=40,
tip="The salesman let me choose the mileage before we discussed the price.",area="city",poi=2482},
{label="Dynamix Fitness",x=-367.4,y=1510,z=4,radius=135,limit=38,
tip="My membership has survived three changes of management without a visit from me.",area="city",poi=209},
{label="Y Hotel Outdoor Bar",x=2061.3,y=1608.3,z=4.7,radius=155,limit=38,
tip="At the Y, I once charged a drink to a room the hotel had yet to build.",area="city",poi=752},
{label="Mamma Cita's Cafe - Ocean Beach",x=1682.6,y=1343.9,z=3.1,radius=145,limit=36,
tip="Mamma Cita's coffee gave me time to reconsider an apology I had nearly made.",area="city",poi=542},
{label="Vice City Pawn",x=-669.3,y=1173.8,z=4.1,radius=145,limit=36,
tip="I bought my watch back here and found somebody had kindly wound it.",area="city",poi=255},
{label="Rideout Customs",x=-872.3,y=975,z=4.8,radius=140,limit=39,
tip="I asked for a discreet color and was shown a photograph of my own car.",area="city",poi=59},
{label="Black Spot Tattoo",x=1798.3,y=965.8,z=4,radius=140,limit=36,
tip="A lady here offered to put a date under my name once I was through with it.",area="city",poi=218},
{label="Aural Expert",x=1576.3,y=512.1,z=3.5,radius=145,limit=38,
tip="I tried a pair of headphones here and heard a little cough I recognized.",area="city",poi=764},
{label="Galina Ballet Opera House Deli",x=-497.8,y=688.3,z=3.6,radius=160,limit=44,
tip="The deli once sold me a sandwich in two acts, with a pickle at the interval.",area="city",poi=457},
{label="Wildland Zoo Beach Bar",x=105.7,y=583.3,z=3.1,radius=135,limit=34,
tip="I rather envy an animal whose visiting hours are posted in advance.",area="city",poi=742},
{label="Caribbean Cuisine",x=-1376.3,y=439.4,z=2.4,radius=135,limit=35,
tip="I still owe the cook an apology for asking how hot the sauce could possibly be.",area="city",poi=1684},
{label="Muscle Sands",x=2016.1,y=403.8,z=3.2,radius=155,limit=42,
tip="It takes considerable strength to put a weight down quietly on a public beach.",area="city",poi=211},
{label="Las Palomas Restaurant",x=-1015,y=164.4,z=1.5,radius=135,limit=35,
tip="I booked a table for one here and was asked if I was quite sure.",area="city",poi=2075},
{label="Crust Fund - Downtown",x=-387.2,y=323.7,z=3,radius=150,limit=40,
tip="The last time I bought a slice here the fellow cut round a thumbprint for me.",area="city",poi=405},
{label="Lizzy's Glizzies",x=-17.1,y=98.2,z=2.9,radius=145,limit=36,
tip="Lizzy once asked whether I was any relation, a courtesy I seldom receive.",area="city",poi=527},
{label="The Good Dough Bagel Co. - Downtown",x=-862,y=87.7,z=2.9,radius=135,limit=34,
tip="I have a standing order for a dozen bagels and a private arrangement for the thirteenth.",area="city",poi=686},
{label="Spire Theatre",x=-1212.8,y=73.4,z=1.1,radius=140,limit=36,
tip="At the Spire I once applauded a man who was trying to find his seat.",area="city",poi=2466},
{label="Romeo Cole Beachside Bar",x=2015,y=-54.4,z=2.8,radius=150,limit=38,
tip="A beach bar is a poor place to resign if your employer has bought the next round.",area="city",poi=632},
{label="Spicy Mermaid Outdoor Bar",x=-475.1,y=-208.8,z=3.4,radius=150,limit=40,
tip="The Mermaid sent me a birthday drink in April and I have kept that birthday.",area="city",poi=654},
{label="Gino's Nitrogen Ice Cream",x=-990.5,y=-1020.3,z=2.6,radius=145,limit=36,
tip="Gino's is the only place I have been asked how cold I wanted my ice cream.",area="city",poi=460},
{label="Frank's Waffles",x=-1210.3,y=-1216.9,z=3.9,radius=140,limit=35,
tip="Frank gave me a little jug of syrup and left the important decisions to me.",area="city",poi=452},
{label="Voodoo Tiki",x=-1267.2,y=-1631.6,z=8.7,radius=145,limit=36,
tip="I took the little umbrella home and have since mislaid the suit it came in.",area="city",poi=738},
{label="Reggie's Family Soul Food",x=-1977.6,y=-2003.8,z=4.9,radius=155,limit=42,
tip="Reggie once packed me a second supper on the strength of my appearance.",area="city",poi=621},
{label="The Rusty Anchor Outdoor Bar",x=-2258.6,y=-5264.9,z=4.3,radius=155,limit=38,
tip="My tab at the Anchor is old enough to order a drink of its own.",area="keys",poi=692},
{label="The Inked Mermaid",x=-2115.6,y=-5481.2,z=5.2,radius=140,limit=34,
tip="The Mermaid quoted me by the letter, so I am grateful to both my parents.",area="keys",poi=2572},
{label="Key Lento Yard Sale",x=-2278.8,y=-5542.7,z=3.3,radius=140,limit=37,
tip="I found my good hat at this sale a full day before I noticed it was gone.",area="keys",poi=118},
{label="The Cheeky Mutineer",x=-2530.2,y=-5715.5,z=3.1,radius=145,limit=36,
tip="I made a small speech on loyalty here and the barman gave me a drink on the house.",area="keys",poi=680},
{label="Island Dreams Boat Charters",x=-2028.1,y=-5704.3,z=5.6,radius=150,limit=35,
tip="I always ask a charter captain what time he expects to be missed.",area="keys",poi=2002},
{label="Key Lento Canoes & Kayaks",x=-2312.9,y=-5732,z=4.2,radius=140,limit=33,
tip="A canoe for two is quite a good place to find out who thought of the outing.",area="keys",poi=2037},
{label="Key Lento Candy",x=-2661.8,y=-6095.5,z=4.4,radius=145,limit=35,
tip="The last time I bought a quarter pound of fudge here I ate the evidence by the ounce.",area="keys",poi=506},
{label="Shrimp & Save",x=-2812.4,y=-6320.6,z=4.7,radius=150,limit=39,
tip="I have always admired a grocer who can propose dinner and a pension in three words.",area="keys",poi=645},
{label="Psychic Fortune Teller",x=-2956.1,y=-6512,z=4.6,radius=150,limit=35,
tip="The lady told me I would be back, then gave me an appointment.",area="keys",poi=2338},
{label="The Siren's Chest",x=-3177.8,y=-6659.3,z=4,radius=155,limit=39,
tip="I had a ring valued here and took the precaution of sitting down first.",area="keys",poi=824},
{label="Lennie's Diner",x=-5173.8,y=6900.4,z=39,radius=160,limit=46,
tip="Lennie once warmed my coffee three times before asking who had let me down.",area="county",poi=523},
{label="Paradise Wines Vineyard Bar",x=-3351.4,y=5342,z=45,radius=175,limit=49,
tip="I was invited to describe the finish and said I had been hoping for another glass.",area="county",poi=590},
{label="Thrillbilly Mud Club BBQ Tent",x=-3769.7,y=4909.1,z=18.6,radius=165,limit=44,
tip="At the mud club I was given a clean napkin and a very short time to use it.",area="county",poi=709},
{label="Blood Sugar Tattoo",x=-2744.5,y=4365.1,z=23.5,radius=145,limit=38,
tip="A man here had his wedding date corrected, which I thought unusually hopeful.",area="county",poi=219},
{label="Game Horde",x=-6360,y=3880.7,z=20.3,radius=145,limit=39,
tip="I once paid full price for a game that asked me if I was still there.",area="county",poi=792},
{label="Frontier Mini Golf",x=-278.3,y=3736.3,z=8.6,radius=160,limit=45,
tip="My opponent here made a hole in one and asked if we might start keeping score.",area="county",poi=790},
{label="Leonida Truck Stop",x=-3271.6,y=-2961.4,z=8.8,radius=165,limit=50,
tip="Try the tree line if there's shade, as a trucker's five minutes once cost me an afternoon.",area="county",poi=524},
{label="Swampy Sal's Safari",x=-3303.3,y=1402.7,z=4.7,radius=170,limit=45,
tip="Sal offered me a second trip free if I could persuade the first alligator to sign.",area="county",poi=2502},
{label="Gator Shack",x=-5558.1,y=-1453.5,z=40.3,radius=155,limit=40,
tip="I asked the cook what alligator tasted like and he asked how I liked my chicken.",area="county",poi=458},
{label="Timeless Peculiars",x=-4878.7,y=-3425,z=6.3,radius=145,limit=38,
tip="I sold them a clock that ran a little fast and bought it back a week early.",area="county",poi=827},
{label="Cash's Crawfish",x=-5195.1,y=-3237.7,z=4,radius=140,limit=32,
tip="Cash supplied a bib with my lunch and had the good manners to look away.",area="county",poi=371},
{label="Draper Island",x=-7412.7,y=5068.4,z=6.3,radius=155,limit=36,
tip="I sent a clerk out to Draper for a signature and he came back with a tan.",area="island",poi=1128},
{label="Chicky's Tiki Bar",x=-6322.5,y=-6533.9,z=2.8,radius=145,limit=34,
tip="Out in the Riquezas Keys, Chicky once took a sea captain's word as a deposit.",area="island",poi=378},
{label="Smooth Sand Meditation",x=-8691.6,y=1085.7,z=1.4,radius=135,limit=30,
tip="I went all that way for a little peace and could still hear my watch.",area="island",poi=1241},
}
end)()

local ScenePlay=(function()
local scene={}
local two={Extortion=true,Execution=true,Deal=true}
local stages={
Extortion={"stand_armscrossed_gangvibe","stand_stressed"},
Deal={"stand_cellphone_gangvibe","stand_wait"},
Execution={"stand_generic_gangvibe","sit_ground_depressed"},
Defection={"stand_exhausted"},
Wounded={"sit_ground_exhausted"},
}
local prompts={
Extortion="Challenge the collector on foot within 9 m. H / D-pad Left",
Execution="Warn the captive on foot within 10 m. H / D-pad Left",
Deal="Listen in for 3 seconds. Stay 3 to 10 m from the dealer.",
Defection="Offer protection on foot within 5 m. H / D-pad Left",
Wounded="Give first aid on foot within 3 m. H / D-pad Left",
}
local function alive(c,h)
return h and h~=c.rt.me and c.exists(h)and c.dead(h)==false
end
local function down(c,h)
return c.call("PED::IS_PED_INCAPACITATED","h->b",h)==true
end
local function harmed(c,h)
return c.hit(h,c.rt.me)or(c.rt.car and c.hit(h,c.rt.car))
end
local function gap(c,h,b)
local x,y,z=c.pos(h)
local i,j,k=c.rt.x,c.rt.y,c.rt.z
if b then i,j,k=c.pos(b)end
if not z or not k then return math.huge end
return math.sqrt((x-i)^2+(y-j)^2+(z-k)^2)
end
local function clearView(c,h)
return c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",c.rt.me,h,true,false)==true
end
local function close(c,h,meters)
return not c.rt.car and gap(c,h)<=meters and clearView(c,h)
end
local function help(c,h,meters)
return close(c,h,meters)and c.pressed("H","DPAD_LEFT")
end
local function follow(c,h,target,meters,speed)
c.call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",h,target,16000,meters,speed)
end
local function gesture(c,h,pose,ms)
if not c.NPC.set_scenario(h,pose,{duration_ms=ms,keep_blocking=true})then
c.call("TASK::TASK_STAND_STILL","h,i32->",h,ms)
end
end
local function leave(c,h,threat)
if not alive(c,h)or down(c,h)then return end
if threat and c.exists(threat)and c.NPC.set_flee_from_player(h,threat)then return end
c.NPC.set_ambient_wander(h)
end
local function releaseWatch(c,v)
for _,a in ipairs(v.actors)do
if a.kind=="walker" and alive(c,a.h)then
if a.against==v.lead then c.call("TASK::CLEAR_PED_TASKS","h,b->",a.h,true)end
leave(c,a.h,c.rt.me)
end
end
end

local function removePrompt(c,p)
local list=c.rt.notices
local i=p.card and list and table.find(list,p.card)
if i then table.remove(list,i)end
p.card=nil
end
local function cue(c,p,title,body,seconds)
if not c.w.options.alerts then
removePrompt(c,p)
return
end
local list=c.rt.notices
if p.card and list and table.find(list,p.card)then
p.card.title,p.card.body=title,body
p.card.remaining,p.card.slide=seconds+3,nil
else
local n=if list then#list else 0
c.notify(title,body,seconds)
list=c.rt.notices
if list and#list>n then p.card=list[#list]end
end
end
local function finish(c,v,title,text)
local p=v.play
p.ends=c.w.t+14
v.outcome=title
cue(c,p,title,text,4)
p.card=nil -- the result can outlive a lead's succession or a departure
local actor=v.actors[1].identity
c.S.news(c.w,v.e.kind,text,v.e.site,actor and c.S.context(actor),{person=actor})
c.rt.dirtyAt=c.w.t
end
local function setHealth(c,h,hp)
local zero="0x0000000000000000"
c.call("ENTITY::SET_ENTITY_HEALTH","h,i32,u64,u64,b,b->",h,hp,zero,zero,false,false)
end
function scene.start(c,v)
local kind=v.e.kind
local p={kind=kind}
v.play=p
local first,second=v.actors[1],v.actors[2]
if not stages[kind]or not first or first.kind~="lead" or first.h~=v.lead or not alive(c,v.lead)then return end
if two[kind]then
if not second or second.kind~="contact" or not alive(c,second.h)or second.h==v.lead then return end
p.contact=second.h
end
p.ready=true
for _,a in ipairs(v.actors)do
if not alive(c,a.h)or c.inCombat(a.h)or down(c,a.h)then continue end
local pose=if a.kind=="walker" then "stand_guard_unarmed" elseif a.kind=="contact" then stages[kind][2]else stages[kind][1]
if not pose then continue end
c.call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",a.h,true)
gesture(c,a.h,pose,95000)
end
if kind=="Wounded" and not harmed(c,v.lead)and not down(c,v.lead)and not c.inCombat(v.lead)then
local hp=c.call("ENTITY::GET_ENTITY_HEALTH","h->i32",v.lead)
local cap=c.call("PED::GET_PED_MAX_HEALTH","h->i32",v.lead)
if type(hp)=="number" and hp>=100 and hp==cap then
setHealth(c,v.lead,math.floor(hp*.8))
end
end
end
function scene.approach(c,v)
local p=v.play
if not p or not p.ready or p.start or not alive(c,v.lead)or(p.contact and not alive(c,p.contact))then return end
local kind,h=p.kind,v.lead
p.start=c.w.t
p.name=c.S.displayName(v.actors[1].identity or{uid=v.e.person,name=v.e.name})
local title=kind
if kind=="Defection" or kind=="Wounded" then title=p.name.." needs help" end
cue(c,p,title,prompts[kind],14)
if down(c,h)or c.inCombat(h)or harmed(c,h)then return end
if kind=="Defection" then
follow(c,h,c.rt.me,2.5,2)
for _,a in ipairs(v.actors)do
if a.kind=="walker" and alive(c,a.h)and not down(c,a.h)then follow(c,a.h,h,3,1.15)end
end
elseif p.contact then
if kind=="Execution" then
local preset=c.NPC.LOADOUTS and c.NPC.LOADOUTS.POLICE_OFFICER
if preset and c.NPC.give_loadout then c.NPC.give_loadout(h,preset)end
end
follow(c,h,p.contact,if kind=="Execution" then 2.8 else 1.6,1.1)
end
end

local function deal(c,v,p,t)
local h,b=v.lead,p.contact
local d=gap(c,h)
if(d<3 and clearView(c,h))or down(c,h)or down(c,b)or harmed(c,h)or c.inCombat(h)or c.inCombat(b)then
leave(c,b,c.rt.me)
leave(c,h,c.rt.me)
releaseWatch(c,v)
finish(c,v,"Deal interrupted","The buyer broke off the deal with "..p.name..".")
return
end
local span=gap(c,h,b)
local together=span<=3.5
if span<=2.25 and not p.exchange then
p.exchange=true
gesture(c,h,"stand_checkmap",7000)
gesture(c,b,"stand_cellphone",7000)
end
if together and d>=3 and d<=10 and clearView(c,h)then
p.listen=p.listen or t
if t-p.listen>=3 then
if c.S and c.S.bank then c.S.bank.complete(c.w,v.e)end
if not c.rt.pin then c.rt.pin=v.e.site end
local where=c.C.sites[v.e.site].label
local pin=if c.rt.pin==v.e.site then " Location pinned." else ""
finish(c,v,"Overheard",p.name.." told the buyer to collect at "..where.."."..pin)
end
else p.listen=nil end
if not p.ends and t-p.start>=18 then
if together and c.S and c.S.bank then c.S.bank.complete(c.w,v.e)end
finish(c,v,"Deal over",if together then p.name.." and the buyer went their separate ways."
else "The buyer left before "..p.name.." could close the deal.")
end
if p.ends then
leave(c,b)
leave(c,h)
releaseWatch(c,v)
end
end

local function rescue(c,v,p,t)
local h,b=v.lead,p.contact
local execution=p.kind=="Execution"
local incapacitated=c.call("PED::IS_PED_INCAPACITATED","h->b",b)
if incapacitated==nil then return end
if incapacitated then
finish(c,v,"Victim down","A civilian went down in a confrontation with "..p.name..".")
return
end
local dead=c.dead(h)==true
local leadDown=dead or down(c,h)
local hit=harmed(c,h)
if dead and not hit then
local source=c.call("PED::GET_PED_SOURCE_OF_DEATH","h->h",h)
hit=source==c.rt.me or(c.rt.car and source==c.rt.car)
end
if not p.warned and(hit or(not leadDown and(if execution then help(c,b,10)else help(c,h,9))))then
p.warned=t
leave(c,b,h)
releaseWatch(c,v)
if not leadDown then
if execution then
if p.attack then c.call("TASK::CLEAR_PED_TASKS","h,b->",h,true)end
c.engage(v.actors[1],c.rt.me)
cue(c,p,"Cover the escape","Keep the captive alive until they get clear.",9)
else leave(c,h,c.rt.me)end
end
end
if not execution and p.warned then
local contact=v.actors[2].identity
if contact and c.people and c.people.memory.aid then c.people.memory.aid(contact,"shakedown",v.e.owner,v.e.site)end
finish(c,v,"Extortion stopped","You broke up "..p.name.."'s shakedown before the victim paid.")
return
end
local distance=if p.warned and not leadDown then gap(c,b,h)else 0
if leadDown or(distance>=12 and distance<math.huge)then
if not p.warned then
leave(c,b,h)
releaseWatch(c,v)
finish(c,v,"Threat over","The confrontation with "..p.name.." ended with the civilian alive.")
else
local contact=v.actors[2].identity
if contact then c.people.memory.aid(contact,"rescue",v.e.owner,v.e.site)end
finish(c,v,"Rescue","You saved the captive from "..p.name..".")
end
return
end
if p.warned then
if t-p.warned>=18 then
finish(c,v,"Intervention","You drew "..p.name.."'s attention. The captive's fate is unclear.")
end
elseif not execution then
local span=gap(c,h,b)
if span<=2.25 and not p.demand and not c.inCombat(h)then
p.demand=true
gesture(c,h,"stand_armscrossed_gangvibe",12000)
end
if t-p.start>=15 then
local paid=span<=4
local refused
if paid and c.S and c.S.bank then
local pocket=if Extended then Extended.circumstances else require("./circumstances")
if v.e.billed and not v.e.settled then refused=pocket.shakedown(c.w,v.actors[2].identity)end
if refused then
leave(c,b,h)
releaseWatch(c,v)
leave(c,h)
finish(c,v,"Shakedown failed","Short on cash, the local risked running. "..p.name.." collected nothing.")
return
end
c.S.bank.complete(c.w,v.e)
end
leave(c,b,if refused==false then nil else h)
leave(c,h)
releaseWatch(c,v)
finish(c,v,"Extortion",if paid then p.name.." collected protection money from a local."
else p.name.." left without collecting.")
end
elseif t-p.start>=12 then
if not p.attack then
p.attack=t
cue(c,p,"Execution attempt","Stop the attacker or warn the captive within 10 m. H / D-pad Left",7)
end
if t-p.attack>=20 then
c.call("TASK::CLEAR_PED_TASKS","h,b->",h,true)
leave(c,b,h)
leave(c,h)
finish(c,v,"Execution attempt","The captive was still alive after "..p.name.."'s attack.")
else c.engage(v.actors[1],b)end
end
end

local function helped(c,v,p)
local person=v.actors[1].identity
if not person or person.uid~=v.e.person or person.fallen then return true end
local aid=p.kind=="Wounded"
local memory=c.people.memory
memory.peace(person)
if memory.aid then memory.aid(person,if aid then "aid" else "escape",v.e.owner,v.e.site)end
person.metAt=c.w.t
if not aid and c.S.displace and c.w.bases[v.e.site].head.uid~=person.uid then
local ex=c.S.displace(c.w,v.e.site,person,v.e.owner)
ex.defected=true ex.hurtAt=nil
v.actors[1].identity=ex
if c.people.reunion then c.people.reunion(v.actors[1])end
end
releaseWatch(c,v)
leave(c,v.lead)
finish(c,v,memory.status(person.uid)or "Help given",if aid then "You treated "..p.name.."'s wounds."
else "You sheltered "..p.name.." from the crew chasing them.")
return false
end
local function firstAid(c,v,p,t)
local h=v.lead
if p.check then
local hp=c.call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
if type(hp)=="number" and hp>0 and(not p.before or hp>p.before)
and c.call("PED::IS_PED_INCAPACITATED","h->b",h)==false
and c.call("TASK::IS_PED_IN_WRITHE","h->b",h)==false then
return helped(c,v,p)
elseif t>=p.check then finish(c,v,"First aid","No recovery confirmed for "..p.name..".")end
return false
end
if not p.accepted then
if not help(c,h,3)then return false end
p.accepted=t
cue(c,p,"First aid","Stay beside "..p.name.." for two seconds.",3)
elseif not close(c,h,3.5)then
p.accepted=nil
cue(c,p,"Treatment interrupted",prompts.Wounded,7)
elseif t-p.accepted>=2 then
local hp=c.call("ENTITY::GET_ENTITY_HEALTH","h->i32",h)
if type(hp)~="number" or hp<=0 then return true end
p.check=t+4
if down(c,h)then
c.call("PED::REVIVE_INJURED_PED","h->",h)
else
local cap=c.call("PED::GET_PED_MAX_HEALTH","h->i32",h)
p.before=hp
if type(cap)=="number" and cap>hp then setHealth(c,h,cap)end
end
end
return false
end
local function defection(c,v,p,t)
local h=v.lead
if not p.accepted and help(c,h,5)then
p.accepted=t
follow(c,h,c.rt.me,2,1.8)
cue(c,p,"Protection","Stay within 7 m for six seconds while the pursuers close in.",6)
end
if p.accepted and not close(c,h,7)then
p.accepted=nil
cue(c,p,"Separated",prompts.Defection,7)
end
if p.accepted and t-p.accepted>=6 then
if c.call("PED::IS_PED_INCAPACITATED","h->b",h)~=false then return true end
return helped(c,v,p)
end
if t-p.start>=14 then
for _,a in ipairs(v.actors)do
if a.kind=="walker" and alive(c,a.h)and not down(c,a.h)then
c.engage(a,h)
end
end
end
return false
end
function scene.tick(c,v)
local p,t=v.play,c.w.t
if not p or not p.ready then return true end
if p.ends then return t>=p.ends end
local h,b=v.lead,p.contact
if not c.exists(h)or(b and not c.exists(b))then return true end
if not p.start then return c.dead(h)==true or(b and c.dead(b)==true)or false end
local kind=p.kind
if b then
if c.dead(b)==true then
finish(c,v,"Civilian killed","A civilian died during the encounter with "..p.name..".")
return true
end
if c.dead(b)~=false or c.dead(h)==nil then return true end
if harmed(c,b)or v.actors[2].lastState=="Wounded" then
leave(c,b,c.rt.me)
finish(c,v,"Civilian hit","You hit the civilian in the encounter with "..p.name..".")
elseif kind=="Deal" then
if c.dead(h)then return true end
deal(c,v,p,t)
else rescue(c,v,p,t)end
elseif c.dead(h)~=false then return true
elseif harmed(c,h)or v.actors[1].lastState=="Wounded" or c.inCombat(h)or(kind=="Defection" and down(c,h))then
leave(c,h,c.rt.me)
finish(c,v,"Help lost",p.name.." never reached safety.")
elseif t-p.start>=90 and not p.check and not p.accepted then
releaseWatch(c,v)
leave(c,h)
finish(c,v,"No help",p.name.." was left without help.")
elseif kind=="Wounded" then return firstAid(c,v,p,t)
else return defection(c,v,p,t)end
return false
end
function scene.clear(c,v)
if v.play then
removePrompt(c,v.play)
v.play=nil
end
end
return scene
end)()

local DriveBy=(function()
local parking={}
local api={parking=parking}
local sedan="0xBF0A70C52349C98F" -- vise-validate: model-hash (VISE cookbook four-door)
local zero=string.rep("\0",16)
local required={
"VISE::_CREATE_VEHICLE","STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED",
"MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","ENTITY::GET_ENTITY_MODEL","ENTITY::GET_ENTITY_HEADING",
"VEHICLE::GET_PED_IN_VEHICLE_SEAT","VEHICLE::IS_VEHICLE_SEAT_FREE","ITEMSETS::DESTROY_ITEMSET",
"ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","ENTITY::GET_ENTITY_COORDS",
"VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","ENTITY::GET_ENTITY_SPEED",
"ENTITY::DELETE_ENTITY","ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED","ENTITY::SET_ENTITY_AS_MISSION_ENTITY"
}
function parking.available(c,extra)
local native=c.vise and c.vise.native
if not native or not native.resolve then return false end
for _,list in ipairs({required,extra})do
for _,name in ipairs(list)do
local ok,id=pcall(native.resolve,name)
if not ok or not id then return false end
end
end
return true
end
local function alive(c,h)
return h and h~=c.rt.me and c.exists(h)and c.dead(h)==false
end
local function cast(c:any,v:any)
if v.e.kind~="DriveBy" or not(v.e.rival or v.e.personal)or c.rt.driveCleanup or c.rt.ownershipCleanup then return end
if not parking.available(c,{"PED::SET_PED_INTO_VEHICLE","TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2",
"TASK::TASK_DRIVE_BY","TASK::TASK_VEHICLE_SHOOT_AT_PED"})then return end
local d={age=0,probe=0,driver=v.lead,rivals={}}
local seen={}
for _,a in ipairs(v.actors)do
if not alive(c,a.h)or seen[a.h]or c.call("PED::IS_PED_A_PLAYER","h->b",a.h)~=false then return end
seen[a.h]=true
if a.other then table.insert(d.rivals,a)
elseif a.kind=="lead" and a.h==v.lead then d.lead=a
elseif not d.gunner then d.gunner=a.h
else return end
end
if not d.lead or not d.gunner then return end
if v.e.personal then
if d.rivals[1]or not v.e.z then return end
d.target,d.victim=d.driver,c.rt.me
d.x,d.y,d.z=v.e.x,v.e.y,v.e.z
return d
end
if not d.rivals[1]then return end
d.target=d.rivals[1].h
local x,y,z=c.pos(d.target)
if not z then return end
d.x,d.y,d.z=x,y,z
return d
end

local height,normal,ped=buffer.create(4),buffer.create(16),buffer.create(16)
local function road(call,x,y,z)
buffer.writef32(normal,8,0)
if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+3,height,normal)~=true then return end
local h=buffer.readf32(height,0)
if math.abs(h-z)<3 and buffer.readf32(normal,8)>.92 and call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,h)==true then
return{x=x,y=y,z=h}
end
return nil
end
local function clear(c,p)
local r=c.rt
local delta=(r.x-p.x)^2+(r.y-p.y)^2+(r.z-p.z)^2
return delta>16^2 and delta<108^2
and c.call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",p.x,p.y,p.z,7,0,0)==zero
and c.call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",p.x,p.y,p.z,4,true,true,ped,true,true,true,true)==false
end
local function route(c,d)
local a,r=d.probe*math.pi/16,6+6*math.floor(d.probe/32)
d.probe+=1
local u,v=math.cos(a),math.sin(a)
local x,y=d.x-v*r,d.y+u*r
if c.call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,d.z)~=true then return end
local start=road(c.call,x-u*25,y-v*25,d.z)
if not start or not clear(c,start)then return end
local finish=road(c.call,x+u*46,y+v*46,d.z)
if not finish then return end
for _,t in ipairs({-13,0,12,24,36})do
if not road(c.call,x+u*t,y+v*t,d.z)then return end
end
for _,side in ipairs({-1,1})do
local edge=road(c.call,start.x-v*side,start.y+u*side,start.z)
if not edge or math.abs(edge.z-start.z)>.25 then return end
end
d.start,d.finish,d.u,d.v,d.heading=start,finish,u,v,math.atan2(-u,v)
end

local function nearby(c,p)
local call=c.call
local set=call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
if type(set)~="number" or set<0 then return end
local ok,list=pcall(function()
local n=call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",p.x,p.y,p.z,18,set,2)
if type(n)~="number" or n<0 or n>24 or n~=call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)then return end
local cars={}
for i=0,n-1 do
local item=call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
if type(item)~="number" then return end
local h=call("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","i32->h",item)
if not c.exists(h)then return end
cars[h]=true
end
return cars
end)
call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
return if ok then list else nil
end
local function same(c,h,model)
local id=c.exists(h)and c.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(id)=="string" and id:upper()==(model or sedan):upper()
end
local function occupant(c,h,seat)
return c.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",h,seat)
end
local function vacant(c,h)
if h==c.rt.car then return false end
if c.call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",h)~=3 then return nil end
for i=-1,2 do
local who=occupant(c,h,i)
if who==nil then return nil end
if who~=zero then return false end
local free=c.call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",h,i)
if free~=true then return free end
end
return true
end
local function match(c:any,d:any)
local p,found=d.start,nil
local cars=nearby(c,p)
if not cars then return end
for h in pairs(cars)do
if not d.before[h]and same(c,h,d.model)then
local x,y,z=c.pos(h)
local a=c.call("ENTITY::GET_ENTITY_HEADING","h->f32",h)
local speed=c.call("ENTITY::GET_ENTITY_SPEED","h->f32",h)
if z and((x-p.x)^2+(y-p.y)^2>=1.5^2 or math.abs(z-p.z)>=1.7)then
d.before[h]=true
continue
end
local empty=vacant(c,h)
if empty==false then d.before[h]=true end
if empty and z and a and math.cos(a-d.heading)>.96 and speed and speed<1.5 then
if found then
d.ambiguous=true
return
end
found=h
end
end
end
return found
end
local function release(c,d)
if d.loading then
c.call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",d.model)
d.loading=nil
end
end

function parking.prepare(c:any,d:any)
local call=c.call
if not d.loading then
call("STREAMING::REQUEST_MODEL","u64->",d.model)
d.loading=true
d.limit=d.age+5
end
if not d.queued then
if d.age>d.limit then return "failed","vehicle unavailable" end
if call("STREAMING::HAS_MODEL_LOADED","u64->b",d.model)~=true then return "pending" end
if call("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS","u64->i32",d.model)~=4 then return "failed","four seats required" end
local p=d.start
if not clear(c,p)then return "failed","space occupied" end
d.before=nearby(c,p)
if not d.before then return "failed","traffic index unavailable" end
local result=call("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",d.model,p.x,p.y,p.z+.5,d.heading)
if result==0 then return "pending" end
if result~=1 then return "failed","request declined" end
d.queued=d.age
return "pending"
end
d.car=match(c,d)
if d.ambiguous or d.age-d.queued>3 then return "failed","vehicle unconfirmed" end
if not d.car then return "pending" end
release(c,d)
call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",d.car,true,true)
return "ready"
end

function parking.still(c:any,d:any)
if not same(c,d.car,d.model)or not vacant(c,d.car)or c.dead(d.car)~=false then return false end
local x,y,z=c.pos(d.car)
local p=d.start
return z and(p.x-x)^2+(p.y-y)^2+(p.z-z)^2<3^2
and(c.call("ENTITY::GET_ENTITY_SPEED","h->f32",d.car)or 10)<1
end
local function seated(c,d)
return d.car~=c.rt.car and occupant(c,d.car,-1)==d.driver and occupant(c,d.car,0)==d.gunner
and occupant(c,d.car,1)==zero and occupant(c,d.car,2)==zero
end
local function drive(c,d,speed)
local p=d.finish
c.call("TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2","h,v3,f32,i32,i32,f32,f32->",d.car,p.x,p.y,p.z,speed,0,0x104083,5,8)
end
local function progress(c,d)
local x,y,z=c.pos(d.car)
if not z or math.abs(z-d.z)>5 then return end
return(x-d.x)*d.u+(y-d.y)*d.v,x,y
end
local function roadside(c,d)
if d.victim then
if d.victim~=c.rt.me or c.dead(d.victim)~=false then return end
local r=c.rt
if(r.x-d.x)^2+(r.y-d.y)^2<32^2 and math.abs(r.z-d.z)<5 then return r.x,r.y,r.z end
return
end
if not alive(c,d.target)or c.call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",d.target,true,false,false)~=false then return end
local x,y,z=c.pos(d.target)
if z and(x-d.x)^2+(y-d.y)^2<9^2 and math.abs(z-d.z)<4 then return x,y,z end
return nil
end
local function fail(c,reason)
c.log("Drive-by cancelled / "..reason)
return "failed"
end

function api.prepare(c:any,v:any)
local d=v.drive or cast(c,v)
if not d then return fail(c,"cast or native unavailable")end
v.drive=d
d.age+=c.dt
local call=c.call
if d.age>12 then return fail(c,"setup timeout")end
if not alive(c,d.driver)or not alive(c,d.gunner)or not alive(c,d.target)then return fail(c,"actor lost")end
if not d.start then
for _=1,4 do
route(c,d)
if d.start then break end
end
if not d.start then return if d.probe>=96 then fail(c,"no clear road")else "pending" end
d.model=sedan
end
if not d.car then
local state,why=parking.prepare(c,d)
if state=="failed" then return fail(c,why)end
if state=="pending" then return state end
local npc=c.NPC
local preset=npc.LOADOUTS and npc.LOADOUTS.POLICE_OFFICER
if not preset or not npc.give_loadout or not npc.give_loadout(d.gunner,preset)then return fail(c,"loadout unavailable")end
for _,h in ipairs({d.driver,d.gunner})do
if call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,true,false,false)~=false then return fail(c,"actor moved")end
call("TASK::CLEAR_PED_TASKS","h,b->",h,true)
call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",h,true)
call("PED::SET_PED_INTO_VEHICLE","h,h,i32->",h,d.car,if h==d.driver then -1 else 0)
end
d.limit=d.age+1.5
return "pending"
end
if not same(c,d.car)or c.dead(d.car)~=false then return fail(c,"car lost")end
if d.age>d.limit then return fail(c,"boarding or motion unconfirmed")end
if not seated(c,d)then return "pending" end
if not d.rolling then
if v.e and v.e.visiting and c.rt and c.rt.x then
local fast=c.rt.car and(call("ENTITY::GET_ENTITY_SPEED","h->f32",c.rt.car)or 0)>8
local gap=(c.rt.x-d.x)^2+(c.rt.y-d.y)^2+((c.rt.z or d.z)-d.z)^2
if gap>24^2 or fast or(not d.victim and gap>8^2 and call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",c.rt.me,d.target,true,false)==false)then
if not d.victim and not roadside(c,d)then return fail(c,"rival moved")end
d.waiting=true
d.age-=c.dt
return "pending"
end
d.waiting=nil
end
for _,h in ipairs({d.driver,d.gunner})do
call("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
call("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",h,255,false)
end
call("VEHICLE::SET_VEHICLE_ENGINE_ON","h,b,b,b->",d.car,true,true,false)
drive(c,d,10)
d.rolling=true
d.limit=d.age+4
return "pending"
end
local t=progress(c,d)
if t and t>-23 and t<0 and(call("ENTITY::GET_ENTITY_SPEED","h->f32",d.car)or 0)>1 then
if not roadside(c,d)then return fail(c,"rival moved")end
d.elapsed=0
return "ready"
end
return "pending"
end

function api.tick(c:any,v:any)
local d=v.drive
if not d or not d.elapsed or not same(c,d.car)or c.dead(d.car)~=false or not alive(c,d.driver)
or not alive(c,d.gunner)or not seated(c,d)then return true end
d.elapsed+=c.dt
local t,cx,cy=progress(c,d)
if not t or t>36 or d.elapsed>16 then return true end
if d.leaving then return false end
local x,y,z=roadside(c,d)
if not z or t>10 or d.elapsed>7 then
if d.fired then c.call("TASK::CLEAR_PED_TASKS","h,b->",d.gunner,true)end
d.leaving=true
drive(c,d,18)
elseif(not d.victim or v.e.approached)and(cx-x)^2+(cy-y)^2<25^2 and(c.call("ENTITY::GET_ENTITY_SPEED","h->f32",d.car)or 0)>1 then
if not d.fired then
c.call("TASK::TASK_DRIVE_BY","h,h,h,v3,f32,i32,b,u32->",d.gunner,d.victim or d.target,zero,x,y,z,30,45,false,0)
d.fired=d.elapsed
for _,a in ipairs(d.rivals)do
if alive(c,a.h)then c.engage(a,d.gunner)end
end
elseif not d.checked and d.elapsed-d.fired>1.1 then
d.checked=true
if c.call("PED::IS_PED_DOING_DRIVEBY","h->b",d.gunner)==false and
c.call("PED::IS_PED_SHOOTING","h->b",d.gunner)==false then
c.call("TASK::TASK_VEHICLE_SHOOT_AT_PED","h,h,f32->",d.gunner,d.victim or d.target,1.0)
end
end
end
return false
end

function parking.sweep(c:any,key:string)
local d=c.rt[key]
if not d then return end
d.waited+=c.dt or 0
if not d.car and not d.ambiguous then d.car=match(c,d)end
if d.car and same(c,d.car,d.model)then
local b=buffer.create(16)
buffer.writestring(b,0,d.car,16)
if not d.releaseOnly and not d.deleted and vacant(c,d.car)and d.waited<3 then
c.call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",d.car,true,true)
c.call("ENTITY::DELETE_ENTITY","buf->",b)
d.deleted=true
if c.exists(d.car)then return end
elseif not d.releaseOnly and d.waited<2 and d.car~=c.rt.car then return
else
c.call("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED","buf->",b)
end
elseif not d.ambiguous and d.waited<3 then return end
release(c,d)
c.rt[key]=nil
end
function parking.clear(c:any,d:any,key:string)
if not d then return end
if not d.queued then
release(c,d)
return
end
d.waited=0
c.rt[key]=d
parking.sweep(c,key)
end
function api.sweep(c:any)
parking.sweep(c,"driveCleanup")
end
function api.clear(c:any,v:any)
parking.clear(c,v.drive,"driveCleanup")
v.drive=nil
end
return api
end)()

local Memorials=(function()
return{
S4S={x=-637,y=1944.5,z=2.4,label="La Perle by Xero"},-- 1171 near 193 and 1009
M7={x=-3002.6,y=-3243.7,z=10.1,label="Hamlet Car Wash"},-- 1953
Kingfishers={x=-2682,y=-4732.4,z=3.1,label="Grassrivers Center"},-- 1915
FinalChapter={x=-2978.9,y=4638.7,z=25.7,label="Ambrosia Raceway Park"},-- 1501
Kolt={x=-6536.8,y=3975.8,z=9.6,label="Gellhorn Drive-In"},-- 1896
Polilla={x=-4582.9,y=-3290.2,z=2.7,label="Royal Bay Marina"},-- 2389
PTT={x=-1769.9,y=-2504.4,z=5.8,label="Chacey's - Southside"},-- 374
Guardia={x=-1220.4,y=-120.2,z=2.1,label="Riverbank Waterside Bar"},-- 629
Independent={x=1322.3,y=301,z=3.9,label="Harrison Harbor"},-- 1964
}
end)()

local Encounters=(function()
local E={}
local play=ScenePlay or require("./sceneplay")
local places=Memorials or require("./memorials")
local car=DriveBy or require("./driveby")
local paired={Execution=true,Deal=true,Extortion=true}
local staged={Execution=true,Deal=true,Extortion=true,Wounded=true,Defection=true}
local special={Ambush=true,Funeral=true,DriveBy=true,Informant=true}
local civilian={"0x37E46824DE0001A9","0xFD8BE3600D59CC8B","0x58F87C69C353258B"}
function E.pace(w,rt,dt,cfg)
if not cfg.encounters or(cfg.arrivalQuiet or 0)<=0 then return end
local last=rt.travelSample
local settling=not last
if last then
local dx,dy,dz=rt.x-last.x,rt.y-last.y,rt.z-last.z
settling=dx*dx+dy*dy+dz*dz>math.max(2,dt*12)^2
else
last={}
rt.travelSample=last
end
local arrived=last.car and not rt.car
last.x,last.y,last.z,last.car=rt.x,rt.y,rt.z,rt.car
if settling or arrived then
w.encounterAt=math.max(w.encounterAt,w.t+dt+cfg.arrivalQuiet)
rt.street=nil
end
end
function E.streetOwner(rt,people,closest)
local seen,owner={},nil
local function mixed(h)
if not h or seen[h]then return end
seen[h]=true
local group=people.streetMember(h)
if not group then return end
if owner and owner~=group then return true end
owner=group
end
for h,a in pairs(people.transient)do
if a.owner~="Civilian" and a.owner~="Animal" and mixed(h)then return end
end
for h in pairs(rt.outside or{})do if mixed(h)then return end end
for i=0,8 do
local r=if i==0 then 0 else 22
local x,y=rt.x+r*math.cos(i*math.pi/4),rt.y+r*math.sin(i*math.pi/4)
local rows=rt.candidates and rt.candidates(x,y,rt.z,16)
if rows then
for _,h in ipairs(rows)do if mixed(h)then return end end
elseif mixed(closest(x,y,rt.z,16,true))then return end
end
return owner
end
function E.loss(w,p,owner,site)
local list=w.losses or{}
for _,q in ipairs(list)do
if q.uid==p.uid or(owner==q.owner and w.t-q.at<=3600 and(q.revealed or w.t-q.at<60))then return end
end
table.insert(list,1,{uid=p.uid,name=p.name,owner=owner,at=w.t,site=site})
if#list>5 then
local i=#list
while i>1 and list[i].revealed and w.t-list[i].at<=3600 do i-=1 end
table.remove(list,i)
end
w.losses=list
end
function E.memorial(w,owner,x,y,revealed,radius)
if not w.losses then return end
local chosen,where,host
for _,loss in ipairs(w.losses or{})do
local spot=places[loss.owner]
if not spot or(owner and owner~=loss.owner)or loss.at+60>w.t or w.t-loss.at>3600
or(revealed and not loss.revealed)
or(x and(spot.x-x)^2+(spot.y-y)^2>(if loss.revealed and radius then radius else 110)^2)then continue end
for i,b in ipairs(w.bases)do
if b.owner==loss.owner and not b.vacantUntil and not b.head.due and not b.head.fallen
and b.head.uid~=loss.uid and not(w.war and w.war.site==i)and not(w.claim and w.claim.site==i)then
if loss.revealed then return loss,spot,i end
if not chosen then chosen,where,host=loss,spot,i end
break
end
end
end
return chosen,where,host
end
function E.ground(spot,walkable,clear)
for n=0,15 do
local a,r=n*2.399963,if n==0 then 0 else 3+math.floor(n/4)*4
local x,y=spot.x+math.cos(a)*r,spot.y+math.sin(a)*r
local p=walkable(x,y,spot.z,nil,"huntGround")or walkable(x,y,spot.z,nil,"auto")
if p and(p.x-spot.x)^2+(p.y-spot.y)^2<=19^2 and math.abs(p.z-spot.z)<5 and clear(p)then return{p}end
end
return{}
end
function E.choose(w,e,person,remembered,pick,S,loss)
local function odds(n)return pick(w,100)<=n end
if loss then
e.kind="Funeral" e.memorial=loss e.party=3
elseif e.rival then
if w.lastVisit~="DriveBy" and odds(42)then e.kind="DriveBy" e.party=3 end
elseif remembered and(person.hurtAt or(person.grudge or 0)>0 or person.motive)
and not(S.peaceful and S.peaceful(person.uid))then
if person.hurtAt and w.lastVisit~="Wounded" and odds(12)then
e.kind="Wounded" e.party=1
else
local options={"Reprisal","Ambush"}
if w.families[e.owner].funds>=280 then table.insert(options,"DriveBy")end
e.kind=options[pick(w,#options)]
if e.kind=="DriveBy" then e.personal=true e.party=2
elseif e.kind=="Ambush" then e.party=3 end
end
elseif remembered and person.hurtAt and w.lastVisit~="Wounded" and odds(29)then
e.kind="Wounded" e.party=1
elseif not remembered or odds(34)then
local k=pick(w,100)
local kind=if k<=16 then "Extortion" elseif k<=30 then "Deal" elseif k<=39 then "Execution"
elseif k<=46 then "Defection" elseif k<=55 then "Informant" else nil
if kind and w.lastVisit~=kind and(kind~="Defection" or(not remembered and#(w.displaced or{})<18))then
e.kind=kind
e.party=if kind=="Informant" then 1 elseif kind=="Extortion" and odds(40)then 3 else 2
end
end
end
function E.returnVisit(w,person,peace,job,pick)
if pick(w,100)>40 then return false,false end
local canMeet=not w.plan and w.lastVisit~="Reunion" and(w.reunionGap or 0)==0
and(w.lastReunion~=person.uid or w.t-(w.reunionAt or 0)>=1200)
if peace then return canMeet,canMeet end
local quiet=canMeet and pick(w,12)==1
return not job or quiet,quiet
end
function E.commit(w,e)
if e.kind=="Reunion" then
w.reunionGap=3
w.lastReunion=e.person
w.reunionAt=w.t
elseif(w.reunionGap or 0)>0 then
w.reunionGap-=1
end
w.lastVisit=e.kind
if e.memorial then
for i,loss in ipairs(w.losses or{})do
if loss.uid==e.memorial.uid then table.remove(w.losses,i)break end
end
end
end
function E.cast(c,v,from,lead,group,add,walkable,clear)
local e=v.e
if not(special[e.kind]or staged[e.kind])then return false end
local seed=math.atan2(c.rt.y-from.y,c.rt.x-from.x)
for slot=2,e.party do
local contact=slot==2 and paired[e.kind]
local rival=e.kind=="DriveBy" and slot>2
local base=if rival then c.C.groups[e.rival]else group
local model=if contact then civilian[1+e.person%#civilian]else base.models[2+slot%2]
local angle=seed+(if e.kind=="Ambush" then(if slot==2 then 1.08 else -1.08)
elseif e.kind=="Defection" then math.pi else(slot-2)*2.25+.7)
local radius=if e.kind=="Defection" then 11 elseif e.kind=="Ambush" then 14 elseif rival then 9 else 4.3
for n=0,5 do
local a=angle+n*1.047
local p=walkable(from.x+math.cos(a)*radius,from.y+math.sin(a)*radius,from.z,nil,"huntGround")
if not p or math.abs(p.z-from.z)>1.5 or not clear(p)then continue end
local before=#v.rows
add(p,model,if contact then "contact" else "walker",rival,contact)
if#v.rows>before then
local row=v.rows[#v.rows]
row.civilian=contact or nil
row.hidden=e.kind=="DriveBy" and not rival
row.face=math.atan2(p.x-from.x,from.y-p.y)
break
end
end
end
return true
end
local function role(c,v,a)
local e=v.e
if a.civilian then
a.owner="Civilian"
a.identity=c.S.identity(c.w,"Civilian",nil,true,a.p.x,a.p.y)
a.peaceful=true
elseif a.kind=="lead" then
a.owner=e.owner a.identity=c.S.roster(c.w,e.site,e.person)
a.peaceful=e.kind=="Wounded" or e.kind=="Defection" or e.kind=="Informant"
end
if e.kind=="Funeral" then a.peaceful=true end
end
function E.prepare(c,v)
local e,k=v.e,v.e.kind
if special[k]or staged[k]then
if not v.cast then
v.cast=true
for i,a in ipairs(v.actors)do
if not c.exists(a.h)or c.dead(a.h)~=false then return "failed" end
role(c,v,a)
end
if paired[k]and not v.contact then return "failed" end
if(k=="Defection" or k=="Funeral" or k=="Ambush")and#v.actors<2 then return "failed" end
end
if k=="DriveBy" then
local state=car.prepare(c,v)
if state=="failed" and e.personal and not(v.drive and v.drive.car)then
car.clear(c,v)
e.kind="Reprisal" e.personal=nil e.party=#v.actors
for _,a in ipairs(v.actors)do
c.call("ENTITY::SET_ENTITY_VISIBLE","h,b->",a.h,true)
c.call("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",a.h,255,false)
end
return "ready"
end
return state
end
end
return "ready"
end
function E.start(c,v)
local k=v.e.kind
if not(special[k]or staged[k])then return false end
v.phase="scene"
if k=="Defection" then
local model=c.C.womanModel(v.actors[1].model)
local p=v.e.member or c.S.identity(c.w,v.e.owner,nil,not model)
if model then p.look=model:upper()end
v.actors[1].identity=p
v.e.person,v.e.name=p.uid,p.name
end
if staged[k]then play.start(c,v)
elseif k=="Funeral" or k=="Informant" then
for i,a in ipairs(v.actors)do
local pose=if k=="Informant" then "stand_wait" elseif i==1 then "sit_ground_depressed" else "stand_stressed"
c.NPC.set_scenario(a.h,pose,{duration_ms=if k=="Funeral" then 360000 else 180000})
end
elseif k=="Ambush" then
for i,a in ipairs(v.actors)do
if c.NPC.LOADOUTS and c.NPC.give_loadout then c.NPC.give_loadout(a.h,c.NPC.LOADOUTS.POLICE_OFFICER)end
local gesture=if i==1 then "stand_cellphone_gangvibe" elseif i%2==0 then "stand_smoke" else "stand_guard_unarmed"
if not c.NPC.set_scenario or not c.NPC.set_scenario(a.h,gesture,{duration_ms=98000,keep_blocking=true})then
c.call("TASK::TASK_STAND_STILL","h,i32->",a.h,98000)
end
end
end
return true
end
function E.approach(c,v)
local e,k=v.e,v.e.kind
local w,S=c.w,c.S
local p=v.actors[1].identity or S.roster(w,e.site,e.person)
if not p then return end
local name=S.displayName(p)
if staged[k]then play.approach(c,v)
elseif k=="Ambush" then
S.say(w,"Ambush",name.." set a trap. Watch the flanks.",e.site,S.context and S.context(p),nil,{person=p})
elseif k=="Funeral" then
local loss=e.memorial
local text=c.C.groups[e.owner].label.." gathered to mourn "..loss.name.."."
S.news(w,"Funeral",text,e.site,"You killed "..loss.name..". "..name.." attended the service.",{person=loss})
if w.options.alerts then c.notify("In memory of "..loss.name,"Stand quietly with the mourners for 20 seconds.",9)end
elseif k=="Informant" and w.options.alerts then
c.notify("Informant",name.." has a tip. Meet them on foot within 5 m.",8)
end
end
function E.tick(c,v,near)
local e,k=v.e,v.e.kind
local w,S=c.w,c.S
if staged[k]then return play.tick(c,v)end
if k=="DriveBy" then
local done=car.tick(c,v)
if v.drive and v.drive.fired and not v.reported then
v.reported=true
local victim=if e.personal then "you" else c.C.groups[e.rival].label
S.news(w,"DriveBy",c.C.groups[e.owner].label.." opened fire on "..victim.." from a passing car.",nil,
e.name.." was behind the wheel.",{person=v.actors[1].identity})
end
return done
end
if k=="Ambush" then
if e.approached or c.inCombat(v.lead)or c.hit(v.lead,c.rt.me)then
for _,a in ipairs(v.actors)do
if c.exists(a.h)and c.dead(a.h)==false and not a.prone then c.engage(a,c.rt.me)end
end
end
return
end
if not e.approached or v.settled then return end
for _,a in ipairs(v.actors)do
if c.dead(a.h)or c.inCombat(a.h)or c.hit(a.h,c.rt.me)or(c.rt.car and c.hit(a.h,c.rt.car))then
v.settled=true v.outcome="interrupted" return
end
end
if c.rt.car or near>(if k=="Funeral" then 7 else 5)or c.ui.open or c.ui.talk
or c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",c.rt.me,v.lead,true,false)~=true then
v.stood=nil return
end
if k=="Funeral" and c.call("PED::IS_PED_SHOOTING","h->b",c.rt.me)==true then v.stood=nil return end
v.stood=v.stood or w.t
if w.t-v.stood<(if k=="Funeral" then 20 else 1.5)then return end
v.settled=true
v.outcome=if k=="Funeral" then "respects paid" else "tip received"
local p=S.roster(w,e.site,e.person)
if not p then return end
if k=="Funeral" then
c.people.memory.peace(p)
S.say(w,"Respect",S.displayName(p).." let you stand with the family.")
else
local raid=w.plan and w.plan.attacker==e.owner and S.raidTime(w)~="Pending"
local at=if raid then w.plan.site else S.findLead(w,e.owner,p.uid)or e.site
local b,place=w.bases[at],c.C.sites[at].label
if not c.rt.pin then c.rt.pin=at end
S.discover(w,at)
local line
if raid then
line=c.C.groups[e.owner].label.." plan to hit "..place.." at "..S.raidTime(w).."."
else
b.tipUid=b.head.uid
if w.seek==b.head.uid then w.seek=nil end
line=if p.uid==b.head.uid then S.displayName(p).." runs "..place..". "..p.trait.." type."
else S.displayName(p).." named "..b.head.name.." as the "..S.rank(w,at):lower().." at "..place.."."
end
S.say(w,"Informant",line,at,nil,if raid then "Planned" else nil,{person=p})
end
end
function E.progress(c,v,near)
local e,t=v.e,c.w.t
if v.drive then return false end
local rivals,fighting,talking=false,false,false
for _,a in ipairs(v.actors)do
if c.exists(a.h)and c.dead(a.h)==false then
if a.other then rivals=true end
if c.ui.talk and c.ui.talk.h==a.h then talking=true end
if c.inCombat(a.h)then fighting=true end
end
end
if v.phase=="skirmish" and not rivals then v.outcome="rivals defeated" end
if v.broken then v.outcome="reunion broken" end
if fighting or talking then
v.resolvedAt=nil
e.ends=math.max(e.ends,t+45)
elseif v.outcome then
v.resolvedAt=v.resolvedAt or t
local linger=if near<25 then 180 else 60
e.ends=math.max(e.ends,v.resolvedAt+linger+1)
return near>65 or t-v.resolvedAt>=linger
elseif near<=70 and(v.stood or(v.play and(v.play.accepted or v.play.check))
or(v.discovered and t-v.discovered<300 and(e.quiet or e.kind=="Meeting" or e.kind=="Informant" or e.kind=="Funeral")))then
e.ends=math.max(e.ends,t+30)
end
return false
end
function E.clear(c,v)
if v.play then play.clear(c,v)end
if v.drive then car.clear(c,v)end
end
E.sweep=car.sweep
return E
end)()

local Ownership=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local loadModule=require
local parking=(DriveBy or loadModule("./driveby")).parking
local api={}
local zero=string.rep("\0",16)
local key="ownershipCleanup"
local styles={
Crew={"0xAC66DA55BED1EB5F","stand_checkmap","stand_drink"},-- vise-validate: model-hash (Baller)
S4S={"0x334A71C4C0F2E29E","stand_drink_gangvibe","stand_generic_gangvibe"},-- vise-validate: model-hash (Primo)
M7={"0x8DB3B5E206EACA67","stand_smoke_gangvibe","stand_armscrossed_gangvibe"},-- vise-validate: model-hash (Emperor)
Kingfishers={"0x109C27150483CB0F","stand_checkmap","stand_smoke"},-- vise-validate: model-hash (Dorado)
FinalChapter={"0x6CA96923A869BA29","stand_armscrossed_gangvibe_smoke","stand_drink"},-- vise-validate: model-hash (Arcturus)
Kolt={"0x98DF87F7F6F8963D","stand_tablet","stand_write_notebook"},-- vise-validate: model-hash (Rebla GTS)
Polilla={"0xF859BABFBA9680C7","stand_cellphone_gangvibe","stand_drink_gangvibe"},-- vise-validate: model-hash (Intruder)
PTT={"0xD955DFF62D34D472","stand_clipboard_inventory","stand_cellphone_gangvibe"},-- vise-validate: model-hash (Impaler)
Guardia={"0x2E0B7176D1978A5C","stand_inspect","stand_armscrossed"},-- vise-validate: model-hash (Dubsta)
Independent={"0x096412BE222F408B","stand_write_notebook","stand_smoke"},-- vise-validate: model-hash (Feroci)
}

local height,normal=buffer.create(4),buffer.create(16)
local function floorAt(call,x,y,z)
buffer.writef32(normal,8,0)
if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+2,height,normal)~=true
or buffer.readf32(normal,8)<.985 then return nil end
local floor=buffer.readf32(height,0)
if math.abs(floor-z)>2 or call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,floor)~=false then return nil end
return floor
end
local function shoulder(c,s,d)
local call,p=c.call,s.center
local a,r=d.probe*math.pi/8,12+8*math.floor(d.probe/16)
d.probe+=1
local u,v=math.cos(a),math.sin(a)
local x,y=p.x+r*u,p.y+r*v
if call("PATH::IS_POINT_ON_ROAD","v3->b",x+6*u,y+6*v,p.z)~=true then return end
local z=floorAt(call,x,y,p.z)
if not z or(x-c.rt.x)^2+(y-c.rt.y)^2<17^2
or call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,z+1)~=0 then return end
local wet=call("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",x,y,z+.5,height)
if wet~=false and not(wet==true and buffer.readf32(height,0)<z-.3)then return end
for _,side in ipairs({-1.3,1.3})do
for _,along in ipairs({-2.8,2.8})do
local h=floorAt(call,x+u*side-v*along,y+v*side+u*along,z)
if not h or math.abs(h-z)>.16 then return end
end
end
local id=call("SHAPETEST::START_SHAPE_TEST_BOX","v3,v3,v3,i32,i32,h,i32->i32",
x,y,z+1.4,6,6,2.2,0,0,0,2,511,zero,0)
if type(id)=="number" and id>0 then
d.box,d.at=id,d.age
d.candidate,d.heading={x=x,y=y,z=z},a
end
end
local hit,point,norm,entity=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
local function checkBox(c,d)
buffer.writei32(hit,0,1)
local status=c.call("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",d.box,hit,point,norm,entity,false)
if status==1 and d.age-d.at<.6 then return end
d.box=nil
if status==2 and buffer.readi32(hit,0)==0 then d.start=d.candidate end
end
local function stopCar(c,o,reason)
local d=o.vehicle
if not d then return end
o.vehicle=nil
if d.car and not parking.still(c,d)then d.releaseOnly=true end
parking.clear(c,d,key)
if reason then c.log("Parking skipped / "..o.owner.." / "..reason)end
end
local function park(c,s,o)
local d=o.vehicle
if not d then return end
d.age+=c.dt
if d.car then
if d.age>=(d.check or 0)then
d.check=d.age+.5
if not parking.still(c,d)then stopCar(c,o)end
end
return
end
if d.age>12 then
stopCar(c,o,"timeout")
return
end
if d.box then checkBox(c,d)end
if not d.start then
if d.box then return end
if d.probe>=48 then
stopCar(c,o,"no clear shoulder")
return
end
for _=1,2 do
shoulder(c,s,d)
if d.box or d.probe>=48 then break end
end
return
end
local status,why=parking.prepare(c,d)
if status=="failed" then stopCar(c,o,why)
elseif status=="ready" then
d.check=d.age+1
if c.S and c.S.bank then c.S.bank.vehicle(c.w,s.owner)end
c.log("Parked / "..s.center.label.." / "..s.owner)
end
end

local function calm(call,h)
return call("PED::IS_PED_IN_COMBAT","h,h->b",h,zero)==false
and call("PED::IS_PED_SHOOTING","h->b",h)==false
end
local function eligible(c,s,a)
local r,call,h=c.rt,c.call,a.h
if a.owner~=s.owner or s.roster[h]~=a or not a.identity or(a.role~="head" and a.role~="guard")
or(a.role=="head" and(r.focus~=h or a.identity.uid~=s.uid))
or a.staff or a.transferred or a.reinforcement or a.down or a.killed or a.prone or a.calm
or a.against or a.intruder or a.objective or a.warnedAt or a.postBlock
or h==r.me or duty.byHandle(r,h)or not c.exists(h)or c.dead(h)~=false then return end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if type(model)~="string" then return end
if a.onDuty and not a.resident and s.guest then
if not a.group or a.site~=s.i or model:upper()~=a.model
or call("PED::GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",h)~=a.group then return end
else
if s.owner==c.C.player or not(a.arrived and s.guest or
(a.resident and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==false))then return end
local matched=false
for _,id in ipairs(c.C.groups[s.owner].models)do
if id:upper()==model:upper()then
matched=true
break
end
end
if not matched then return end
end
local x,y,z=c.pos(h)
if not z or(x-s.center.x)^2+(y-s.center.y)^2>38^2 or math.abs(z-s.center.z)>3
or(x-r.x)^2+(y-r.y)^2<3^2 or(call("ENTITY::GET_ENTITY_SPEED","h->f32",h)or 1)>=.25
or call("PED::IS_PED_A_PLAYER","h->b",h)~=false or call("PED::IS_PED_HUMAN","h->b",h)~=true
or call("PED::_IS_PED_A_COP","h->b",h)~=false or call("PED::IS_PED_FLEEING","h->b",h)~=false
or call("PED::IS_PED_INCAPACITATED","h->b",h)~=false or call("PED::IS_PED_RAGDOLL","h->b",h)~=false
or call("PED::IS_PED_FALLING","h->b",h)~=false or call("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=false
or call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,true,false,false)~=false
or call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",h,false)~=false or not calm(call,h)then return end
return{x=x,y=y,z=z,h=h,actor=a}
end
local function gesture(c,p,name)
if c.NPC.set_scenario then
pcall(c.NPC.set_scenario,p.h,name,{duration_ms=6000,keep_blocking=true})
end
end
local function near(c,a,b,radius)
return math.abs(a.z-b.z)<1.6 and(a.x-b.x)^2+(a.y-b.y)^2<=radius^2
and c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",a.h,b.h,true,false)==true
end
local function rounds(c,s,o)
local t=c.w.t
if t<o.nextAt or(s.shift and s.shift.check)then return end
o.nextAt=t+3
local plan,now=c.w.plan,c.w.lastCalendar
if plan and plan.site==s.i and plan.uid==s.uid and plan.at and now and plan.at-now<=3600 then return end
local a,b
for _,row in ipairs(c.rt.actors)do
if row.against or row.intruder or row.calm or row.role=="raider" then return end
if not(a and b)then
local p=eligible(c,s,row)
if p then
if row.role=="guard" and not a then a=p else b=p end
end
end
end
if not a and not b then return end
if not a and o.phase=="return" and t<o.busyUntil-8 then return end
local style=styles[s.owner]
local d=o.vehicle
local car=d and d.car and parking.still(c,d)and{h=d.car,x=d.start.x,y=d.start.y,z=d.start.z}
if o.phase=="face" and a and b and near(c,a,b,4)then
gesture(c,a,style[2])
gesture(c,b,style[3])
elseif o.phase=="meet" and a and b and near(c,a,b,4)then
c.call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",a.h,b.x,b.y,b.z,1200)
c.call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",b.h,a.x,a.y,a.z,1200)
o.phase,o.nextAt="face",t+1.4
return
elseif not o.phase and a and car and near(c,a,car,24)and not near(c,a,car,4)then
c.call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,car.h,8500,2.6,1.1)
o.phase,o.nextAt,o.busyUntil="return",t+9,t+23
return
elseif not o.phase and a and b and not a.actor.resident and c.NPC.set_ambient_wander and near(c,a,b,12)then
local ok,walk=pcall(c.NPC.set_ambient_wander,a.h,{x=b.x,y=b.y,z=b.z,
radius=6,min_length=3,time_between_walks=4,keep_blocking=true})
if ok and walk then
o.phase,o.nextAt,o.busyUntil="return",t+7,t+22
return
end
elseif(o.phase=="return" or not o.phase)and a and b and near(c,a,b,25)then
local close=near(c,a,b,4)
if not close then c.call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",a.h,b.h,9000,1.9,1.1)end
o.phase,o.nextAt,o.busyUntil="meet",t+(if close then .1 else 9.5),t+19
return
else
gesture(c,a or b,style[2])
end
o.phase,o.nextAt,o.busyUntil=nil,t+24,t+7
end

function api.clear(c,s)
if s and s.ownership then
stopCar(c,s.ownership)
s.ownership=nil
end
end
function api.sweep(c)
parking.sweep(c,key)
end
function api.tick(c:any,s:any)
local w,r=c.w,c.rt
local b=w.bases[s.i]
local style=styles[s.owner]
if not style or not b or not r.ready or r.stopped or r.scene~=s or s.center.retired
or s.handoff or s.battle or w.claim or(w.war and w.war.site==s.i)
or(w.job and w.job.active and w.job.site==s.i)or b.owner~=s.owner or b.vacantUntil or b.head.due
or b.head.uid~=s.uid or(s.ownership and(s.ownership.owner~=s.owner or s.ownership.uid~=s.uid))then
api.clear(c,s)
return
end
local o=s.ownership
if o and o.vehicle and o.vehicle.car then park(c,s,o)end
if s.seen or s.alert or c.ui.open or c.ui.talk or r.visit or(w.t-s.since)<4
or(s.center.x-r.x)^2+(s.center.y-r.y)^2>85^2 then
if o and o.vehicle and not o.vehicle.car then stopCar(c,o)end
return
end
if not o then
o={owner=s.owner,uid=s.uid,nextAt=w.t+5}
s.ownership=o
if not r[key]and not r.driveCleanup and parking.available(c,
{"SHAPETEST::START_SHAPE_TEST_BOX","SHAPETEST::GET_SHAPE_TEST_RESULT"})then
o.vehicle={age=0,probe=0,model=style[1]}
end
end
if w.t>=(o.check or 0)then
o.check=w.t+.5
o.quiet=c.call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",r.me)==0 and calm(c.call,r.me)
end
if o.quiet then
if o.vehicle and not o.vehicle.car then park(c,s,o)end
rounds(c,s,o)
elseif o.vehicle and not o.vehicle.car then stopCar(c,o)end
end
return api
end)()

local Notices=(function()
local N={}
local sounds={menu=.3,contract=.68,promotion=.82,death=.15,betrayal=.65,revenge=.68,event=.5}
local priority={contract=7,betrayal=6,revenge=5,death=4,promotion=3,event=2}
local function play(vise,w,s,key)
if not vise.audio or not vise.audio.play or w.options.sounds==false then return end
if w.t<(s.free or 0)then return end
local ok,started=pcall(vise.audio.play,"InPerpetuityAudio/"..key..".wav")
if ok and started then s.free=w.t+sounds[key]end
end
local function relationships(w,s,post)
s.nextLinks=w.t+.5
s.front=w.links and w.links[1]
for _,r in ipairs(w.links or{})do
local prev=s.known[r]
if not prev then
prev={}
s.known[r]=prev
end
if post and not r.dead and r.name then
if r.crossed and not prev.crossed then
post("betrayal","Betrayal",r.name.." remembers the broken truce.")
elseif r.blames and r.loss and r.lossAt and prev.loss~=r.lossAt then
post("revenge","Revenge",r.name.." blames you for the death of "..r.loss..".")
end
end
prev.crossed,prev.loss=r.crossed,r.lossAt
end
end
function N.reset(w,rt)
local s={stories=w.news,head=w.news and w.news[1],known=setmetatable({},{__mode="k"}),pool={}}
rt.bulletins=s
relationships(w,s)
end
function N.menu(vise,w,rt)
if not rt.bulletins then N.reset(w,rt)end
play(vise,w,rt.bulletins,"menu")
end

local multiple={promotion="promotions",death="deaths",betrayal="betrayals",revenge="grudges"}
local deathRanks={Boss=true,Captain=true,Lieutenant=true,Enforcer=true,Manager=true,Foreman=true,Bodyguard=true,Reserve=true}
local function collect(w,rt,s,notify)
local function post(key,title,text,important)
local list=rt.notices
local slot=s.pool[key]
local active=slot and list and not slot.card.slide and w.t-slot.at<6 and table.find(list,slot.card)
local existing
for _,n in ipairs(list or{})do
if n.body==text or(key=="death" and n.title=="Bodyguard" and n.body:sub(-6)==" died."
and text:sub(1,#n.body-6)==n.body:sub(1,-7))then
existing=n
break
end
end
if existing and existing.title=="Bodyguard" then existing.motif=key return end
if active and multiple[key]and slot.card~=existing then
if existing then
if existing.offer or existing.signal or existing.shortcut or existing.pay then return end
table.remove(list,table.find(list,existing))
end
slot.count+=1
slot.card.title=slot.count.." "..multiple[key]
if important and not slot.important then
slot.card.body=text
slot.important=true
end
slot.card.remaining=math.max(slot.card.remaining or 0,3)
return
end
if not existing then
notify(title,text,2.5)
list=rt.notices
existing=list and list[#list]
end
if not existing then return end
existing.motif=key
if existing.title=="Crew" or existing.title=="Grudge" or existing.title=="Rival" then existing.title=title end
if multiple[key]then
s.pool[key]={card=existing,at=w.t,count=1,important=important}
end
end
local news=w.news or{}
local stop=if s.head then table.find(news,s.head)else#news+1
s.head=news[1]
if stop then
for i=stop-1,1,-1 do
local e=news[i]
local k,text=e.who,e.text
if rt.quiet and(k=="DriveBy" or k=="Patrol" or k=="Wire")then continue end
if not text or text=="" or text:find(" was spotted ",1,true)then continue end
if k=="Death" then
local role=e.actor and rt.deathRole and rt.deathRole(e.actor)
if(role and not deathRanks[role])or(not role and e.brief)then continue end
local summary=text:match("^(.- died%.) The last known posting was ")or text
post("death","Death",summary,not e.brief)
elseif k=="Promotion" or(k=="Succession" and(text:find(" now leads ",1,true)or text:find(" took over at ",1,true)))then
post("promotion","Promotion",text)
elseif k=="Betrayal" or(k=="Crew" and text:find(" defected to ",1,true))then
post("betrayal","Betrayal",text)
elseif k=="Revenge" or k=="Reprisal" or(k=="Rival" and text:find(" has come looking for you.",1,true))
or(k=="Grudge" and text:find(" remembers you.",1,true))then
post("revenge","Revenge",text)
elseif k=="DriveBy" then post("event","Drive-by",text)
elseif k=="Informant" then
for index,n in ipairs(rt.notices or{})do
if n.title=="Informant" and n.body:find("Meet them on foot",1,true)and n.body~=text then
table.remove(rt.notices,index)
break
end
end
end
end
end
return post
end

local important={Rescue="event",Alliance="event",Truce="event",Respect="event",["Extortion stopped"]="event",
Ambush="event",Informant="event",["Turf war"]="event",["Defend your turf"]="event",
["Raid underway"]="event",["Takeover failed"]="event",["Leader down"]="death",
["Rival reunion"]="event",Betrayal="betrayal",Revenge="revenge",Promotion="promotion",Death="death"}
function N.tick(vise,w,rt,ui,notify)
local room=vise.storage
if room and room.remove and not rt.noSave and not rt.full then
rt.roomAt=rt.roomAt or w.t+30
if w.t>=rt.roomAt then
rt.roomAt=w.t+600
local ok,fits=pcall(room.set,"room",string.rep("x",8192))
pcall(room.remove,"room")
if ok and fits==false then
rt.full=true
notify("Campaign storage almost full","Restart the game once to make room. If this returns, set max_storage_bytes = 1048576 in vise.ini.",20)
end
end
end
local s=rt.bulletins
if not s or s.stories~=w.news then
N.reset(w,rt)
s=rt.bulletins
end
local changed=w.news and w.news[1]~=s.head
local links=w.links and(changed or s.front~=w.links[1]or w.t>=s.nextLinks)
local enabled=w.options.alerts
if enabled and(changed or links)then
local post=collect(w,rt,s,notify)
if links then relationships(w,s,post)end
elseif not enabled then
s.head=w.news and w.news[1]
if links then relationships(w,s)end
end
local list=rt.notices
if not list or ui.open or ui.talk or rt.noSave then return end
local cue
for i=1,math.min(#list,4)do
local n=list[i]
if n.heard or n.slide then continue end
local key=n.motif or(if n.offer then "contract" elseif n.signal then "event"
elseif n.title:sub(1,13)=="In memory of " then "death" else important[n.title])
if not key then continue end
n.motif=key
if not enabled or w.options.sounds==false then
n.heard=true
continue
end
if w.t<(s.free or 0)then continue end
n.heard=true
if not cue or priority[key]>priority[cue]then cue=key end
end
if cue and(cue=="contract" or w.t>=(s.nextSound or 0))then
play(vise,w,s,cue)
s.nextSound=w.t+2.4
end
end

local text={.98,.985,1}
local detail={.84,.858,.904}
local mint={.42,.9,.73}
local accent={promotion=mint,death={.79,.81,.92},betrayal={1,.69,.35},
revenge={1,.46,.46},event={.48,.75,1},contract={1,.82,.48}}
local function symbol(k,line)
local color=accent[k]or accent.event
local function stroke(x,y,a,b)line(30+x,29+y,30+a,29+b,color,2.2)end
if k=="promotion" then
for _,y in ipairs({-2,4})do
stroke(-7,y,0,y-4)
stroke(0,y-4,7,y)
end
elseif k=="death" then
stroke(-6,8,4,-4)
stroke(4,-4,2,-8)
stroke(2,-8,-2,-8)
stroke(-2,-8,-4,-4)
stroke(-4,-4,6,8)
elseif k=="betrayal" then
stroke(-7,4,-7,-6)
stroke(-7,-6,-1,-6)
stroke(1,6,7,6)
stroke(7,6,7,-4)
stroke(4,-8,-4,8)
elseif k=="revenge" then
stroke(-7,-3,3,-3)
stroke(-7,-3,-2,-8)
stroke(-7,-3,-2,2)
stroke(3,-3,7,1)
stroke(7,1,7,6)
stroke(7,6,1,6)
else
for _,d in ipairs({-1,1})do
stroke(0,-8,3*d,-2)
stroke(3*d,-2,8*d,0)
stroke(8*d,0,3*d,2)
stroke(3*d,2,0,8)
end
end
end

function N.draw(notices,count,bottom,face,width:(string,any)->number,rect,line,label,paragraph,badge,anchor)
local title,font,hint=face(20,true),face(18),face(18,true)
for i=1,math.min(count,#notices)do
local t=notices[i]
local badgeName=t.signal or(if t.shortcut then "Contract" else nil)
local x=if t.motif or badgeName then 58 else 16
local summary=t.body
if t.motif=="death" and t.title~="Bodyguard" and summary:find(" of ",1,true)then
summary=summary:gsub(" died%.$","")
end
local n=width(summary,font)
local span=math.clamp(math.max(n,width(t.title,title),if t.pay then width(t.pay,font)else 0,
if t.shortcut then width(t.shortcut,hint)else 0),239,if t.motif and not badgeName then 372 else 456)
local h=68+(if n>span then 22 else 0)+(if t.pay then 22 else 0)+(if t.shortcut then 23 else 0)
local w=x+span+16
local a=1-(1-(t.arrival or 1))^3
local exit=t.slide or 0
local collapse=math.max(0,exit*2-1)
local visible=1-collapse*collapse*(3-2*collapse)
local opacity=(.2+.8*a)*math.max(0,1-2*exit)
if opacity==0 then
bottom+=(h+8)*visible
continue
end
anchor(w,bottom+h,h,opacity,15*(1-a)+13*exit)
if badgeName then badge(badgeName,30,29,14)
elseif t.motif then symbol(t.motif,line)end
label(t.title,x,10,span,text,title)
local y=paragraph(summary,x,35,span,detail,font,22,2)
if t.pay then
label(t.pay,x,y,span,mint,font)
y+=22
end
if t.shortcut then label(t.shortcut,x,y+1,span,accent.event,hint)end
bottom+=(h+8)*visible
end
end
return N
end)()

local Journal=(function()
local Journal={}
Journal.__index=Journal
local KEY,MAX,BLOCK,BYTES="inPerpetuityJournalV1",10000,128,94
local category={G="Gang",C="Civilian",A="Animal"}
local states={S="Seen",M="Met",W="Wounded",D="Dead",P="Promoted",R="Replaced",X="Departed"}
local codes={}
for k,v in pairs(states)do codes[v]=k end

local function block(data)
return{data=data,All=0,Gang=0,Civilian=0,Animal=0,Dead=0,MetLocal=0}
end
local function count(b,group,status,n)
local filter=category[group]
b.All+=n
b[filter]+=n
if group=="C" and status=="M" then b.MetLocal+=n end
if status=="D" then b.Dead+=n end
end
local function integer(n)
return type(n)=="number" and n>=0 and n<=9007199254740991 and n%1==0
end
local function field(s)
if type(s)~="string" or#s==0 then return nil end
return(s:gsub('[%c~|"\\]'," "))
end
local function clip(s,n)
if#s<=n then return s end
while n>0 and math.floor(string.byte(s,n+1)/64)==2 do n-=1 end
return s:sub(1,n)
end
local function decode(s,personalName)
local uid,g,code,t,site,owner,name,role=s:match("^~(%d+)|([GCA])([SMWDPRX])|(%d+)|(%d+)|([^|]+)|([^|]+)|([^|]+)$")
if not g then return nil end
uid=tonumber(uid)
if personalName and g~="A" then name=personalName(uid,name)end
local rig
if g=="A" then
local base,kind=role:match("^(.+)@(%a+)$")
if kind then role=base rig=kind end
end
return{uid=uid,rig=rig,status=states[code],t=tonumber(t),site=tonumber(site),
owner=owner,name=name,role=if role=="Soldier" or role=="Second" then "Member" else role},g,code
end

local function fold(data)
local s,n=data:gsub("~(%d+)|C(%a)|(%d+)|0|Civilian|","~%1!%2!%3|")
return if n>0 then "!"..s else data
end
local function load(self,items,limit)
if items==nil then return true end
if type(items)~="table" or(not self.plan and#items>160)or(#items==0 and next(items)~=nil)then return false end
for i=#self.blocks+1,math.min(#items,#self.blocks+limit)do
local data=items[i]
if self.plan then
if type(data)~="number" or data<1 or data%1~=0 or data>self.plan.serial then return false end
data=self.storage.get("people."..data)
end
if type(data)~="string" or#data>BLOCK*BYTES then return false end
if data:sub(1,1)=="!" then
data=data:sub(2):gsub("~(%d+)!([SMWDPRX])!(%d+)|","~%1|C%2|%3|0|Civilian|")
if#data>BLOCK*BYTES or self.plan or fold(data)~=items[i]then return false end
end
if data:sub(1,1)~="~" then return false end
local b=block(data)
if self.plan then
b.id=items[i]
b.written=data
elseif self.storage.budget and not self.storage.native then
b.source=data
b.disk=if items[i]==data then fold(data)else items[i]
if b.disk~=items[i]then self.dirty=true end
end
local start=1
while start<=#data do
local stop=data:find("~",start+1,true)or#data+1
local sep=data:find("|",start+1,true)
if not sep or stop-start>BYTES or sep>=stop-3 then return false end
local k=tonumber(data:sub(start+1,sep-1))
local g,code=data:sub(sep+1,sep+1),data:sub(sep+2,sep+2)
if not integer(k)or k<=0 or self.index[k]or not category[g]or not states[code]then return false end
local first=sep+4
for _=1,3 do
local bar=data:find("|",first,true)
if not bar or bar>=stop then return false end
first=bar+1
end
local last=data:find("|",first,true)
if not last or last>=stop or last==first then return false end
local name=data:sub(first,last-1):lower()
if self.reserve then self.reserve(name,k,b)
else self.names[name]=true self.index[k]=b end
count(b,g,code,1)
start=stop
end
if b.All==0 or b.All>BLOCK then return false end
self.blocks[i]=b
self.total+=b.All
if self.plan then self.reader.clean(self,b)end
end
return self.storage.native or self.total<=MAX
end

function Journal:loadNext(limit)
local items=self.loading
local ok,valid=pcall(load,self,items,limit or(if self.reserve then 3 else 8))
if not ok or not valid then
self.log("Journal unreadable. Original records preserved.")
self.blocks,self.index,self.names,self.total,self.locked={},{},{},0,true
self.dirty=nil
elseif items and#self.blocks<#items then return end
self.loading=nil
end

function Journal.new(storage,log,incremental)
local self=setmetatable({storage=storage,log=log or function()end,blocks={},index={},names={},total=0},Journal)
self.key=KEY
local read,history=pcall(storage.get,"encounterReports")
self.reportsUnavailable=not read or(history~=nil and type(history)~="table")
self.entries=if read and type(history)=="table" then history else{}
self.byId={}
for _,row in ipairs(self.entries)do
if type(row)~="table" or not integer(row.uid)or self.byId[row.uid]then
self.reportsUnavailable=true
break
end
self.byId[row.uid]=row
end
local ok,items=pcall(storage.get,KEY)
if storage.native then
self.reader=if Extended then Extended.records else require("./records")
self.reader.paging(self)
self.pending={}
self.misses={}
if type(items)=="table" and items.version==2 then
self.plan=items
items=items.ids
ok=type(items)=="table" and type(self.plan.serial)=="number"
elseif items then self.dirty=true end
if self.reportsUnavailable then ok=false end
if#self.entries>0 and not self.reportsUnavailable then
self.reportsDirty=true
for _,r in ipairs(self.entries)do self.pending[r.uid]=r end
end
end
if ok and items==nil and not storage.native and type(storage.keys)=="function" then
local listed,keys=pcall(storage.keys)
if listed and type(keys)=="table" then
for _,key in ipairs(keys)do
if type(key)=="string" and key~=KEY and key:match("JournalV1$")then
self.key=key
ok,items=pcall(storage.get,key)
break
end
end
end
end
self.loading=if ok then items else false
self:loadNext(if incremental then nil else math.huge)
return self
end

local function compact(self,b)
local blocks=self.blocks
local i=table.find(blocks,b)
if b.All==0 then
table.remove(blocks,i)
if self.retire then self.retire(b)end
return
end
if i>1 and blocks[i-1].All+b.All<=BLOCK then i-=1 end
local a,other=blocks[i],blocks[i+1]
if not other or a.All+other.All>BLOCK then return end
a.data..=other.data
for uid in other.data:gmatch("~(%d+)|")do self.index[tonumber(uid)]=a end
for _,k in ipairs({"All","Gang","Civilian","Animal","Dead","MetLocal"})do a[k]+=other[k]end
table.remove(blocks,i+1)
if self.retire then self.retire(other)end
end

function Journal:members(labels,assign)
if self.locked then return end
local needed=false
for label in pairs(labels)do if self.names[label]then needed=true break end end
if not needed then return end
for _,b in ipairs(self.blocks)do
b.data=b.data:gsub("~(%d+)|([GC])(%a)|(%d+|%d+|)([^|]+)|([^|]+)|([^~]+)",function(id,g,state,stamp,owner,name,role)
local family=labels[name:lower()]
if not family then return end
local civilian=g=="C"
if civilian then
if owner~="Civilian" or(role~="Member" and role~="Local")then return end
b.Civilian-=1 b.Gang+=1
if state=="M" then b.MetLocal-=1 end
owner=family role="Member"
end
local head="~"..id.."|G"..state.."|"..stamp..owner.."|"
local full=assign(tonumber(id),family,not civilian)
self.dirty=true
return head..clip(full,BYTES-#head-1-#role).."|"..role
end)
end
end

local models={["'95 Impaler SZ"]=true,["'98 Stanier"]=true,["Stanier G2"]=true,D7700=true,Allander=true}
function Journal:cleanSightings(w)
if self.locked or self.loading or self.reportsUnavailable or type(w.sightings)~="string" then return end
local notes=w.sightings:gsub("~(%d+)|([^~]*)",function(key,note)
if not note:match("^[1-9]%d*|[^|]+|[^|]*|%d+|[^|]+$")then return end
local uid=tonumber(key)
local b=self.index[uid]
if not b or self.byId[uid]or(w.job and w.job.uid==uid)then return end
local first=b.data:find("~"..key.."|CS|",1,true)
if not first then return end
local stop=b.data:find("~",first+1,true)or#b.data+1
local name=b.data:sub(first,stop-1):match("^~%d+|CS|%d+|0|Civilian|([^|]+)|Local$")
if not models[name]then return end
b.data=b.data:sub(1,first-1)..b.data:sub(stop)
count(b,"C","S",-1)
self.index[uid]=nil
self.total-=1
compact(self,b)
if self.total==0 then table.clear(self.names)end
self.dirty=true self.search=nil
return ""
end)
w.sightings=notes
end

function Journal:record(row)
if self.locked or type(row)~="table" or not integer(row.uid)or row.uid==0
or not integer(row.t)or not integer(row.site)or row.site>999 then return false end
local code,owner,name,role=codes[row.status],field(row.owner),field(row.name),field(row.role)
if not code or not owner or not name or not role or#owner>18 then return false end
local g=if owner=="Animal" then "A" elseif owner=="Civilian" then "C" else "G"
local prefix=string.format("~%.0f|",row.uid)
local head=prefix..g..code..string.format("|%.0f|%d|",row.t,row.site)..owner.."|"
local room=BYTES-#head-1
local rig=if g=="A" and type(row.rig)=="string" and row.rig:match("^%a+$")and#row.rig<=18 then row.rig else nil
local suffix=if rig then "@"..rig else ""
room-=#suffix
role=clip(role,math.max(room-#name,math.floor(room/3)))
name=clip(name,room-#role)
local packed=head..name.."|"..role..suffix
local b=self.index[row.uid]
local blocks=self.blocks
if b then
local start=b.data:find(prefix,1,true)
local stop=b.data:find("~",start+1,true)or#b.data+1
local prior,group,status=decode(b.data:sub(start,stop-1))
if not prior or status=="D" or row.t<prior.t or(code=="S" and status~="S")then return false end
if not row.reunion and prior.status==row.status and prior.name==name and prior.owner==owner
and prior.role==role and prior.rig==rig and prior.site==row.site then return false end
b.data=b.data:sub(1,start-1)..b.data:sub(stop)
count(b,group,status,-1)
compact(self,b)
elseif self.total>=MAX and not self.storage.native then
local tail=blocks[#blocks]
local pos=tail.data:match("()~[^~]+$",-BYTES)
local old,group,status=decode(tail.data:sub(pos))
if not old then return false end
self.index[old.uid]=nil
tail.data=tail.data:sub(1,pos-1)
count(tail,group,status,-1)
compact(self,tail)
else
self.total+=1
end
local front=blocks[1]
if not front or front.All>=BLOCK then
front=block("")
table.insert(blocks,1,front)
end
front.data=packed..front.data
if self.reserve then
self.reserve(name:lower(),row.uid,front)
rawset(self.names,name:lower(),nil)
if self.assigned and self.assigned[row.uid]==name then self.assigned[row.uid]=nil end
else self.names[name:lower()]=true self.index[row.uid]=front end
count(front,g,code,1)
self.search=nil
self.dirty=true
return true
end

local order={"Recent","Name A-Z","Family","Rank"}
local roles={"All ranks","Boss","Captain","Lieutenant","Enforcer","Member","Raider","Foreman"}
local ordinals={}
for i,role in ipairs(roles)do ordinals[role]=string.char(64+i)end
local types={"All","Gang","Civilian","Animal","Dead","Rivals"}
local fields={"order","family","rank"}

local function sameRivals(q,active)
local n=0
for uid,yes in pairs(active)do
if yes then
if not q.ids[uid]then return false end
n+=1
end
end
return n==q.count
end

function Journal:preview(ui)
if not ui.filterCursor and not ui.pick then return ui end
local q={filter=ui.filter,order=ui.order,family=ui.family,rank=ui.rank,person=ui.person}
if ui.filterCursor and ui.filterCursor~=ui.filter then
q.filter=ui.filterCursor q.person=1
if q.filter==3 or q.filter==4 then
q.family=1 q.rank=1
if q.order>2 then q.order=1 end
end
elseif ui.pick then
q.findCol=ui.findCol q.pick=ui.pick
local field=fields[ui.findCol]
q.committed=ui[field]
q[field]=ui.pick
if ui.pick~=q.committed then q.person=1 end
end
return q
end

function Journal:filters(C,teams,ui)
local families=self.families
if not families then
families={"All families"}
for _,key in ipairs(teams)do table.insert(families,C.groups[key].label)end
self.families=families
end
local gang=ui.filter~=3 and ui.filter~=4
local col=ui.findCol
local labels={order[ui.order],families[ui.family],roles[ui.rank]}
local choices=if col==2 then families elseif col==3 then roles
elseif gang then order else{"Recent","Name A-Z"}
return{labels=labels,enabled=gang,col=col,field=fields[col],choice=ui.pick,committed=ui.committed,choices=if ui.pick then choices else nil,
size=#choices,color=teams[ui.family-1],active=ui.family>1 or ui.rank>1}
end

function Journal:find(C,teams,ui,first,limit)
local filter=types[ui.filter]
local active=if filter=="Rivals" then self.rivalIds or{}else nil
if not active and ui.order==1 and ui.family==1 and ui.rank==1 then
self.search=nil
return self:page(filter,first,limit)
end
local q=self.search
local family,rank,sort=teams[ui.family-1],if ui.rank>1 then roles[ui.rank]else nil,ui.order
if not q or q.category~=filter or q.sort~=sort or q.family~=family or q.rank~=rank
or(active and not sameRivals(q,active))then
q={category=filter,sort=sort,family=family,rank=rank,keys={},cursor=1}
if active then
q.ids,q.count,q.blocks={},0,{}
local needed={}
for uid,yes in pairs(active)do
if not yes then continue end
q.ids[uid]=true
q.count+=1
local b=self.index[uid]
if b then needed[b]=true end
end
for _,b in ipairs(self.blocks)do
if needed[b]then table.insert(q.blocks,b)end
end
end
if self.storage.order and sort~=1 and not active and self.total>4096 then
q.stream=self.reader.order(self.storage.order)
self.ordered=true
end
self.search=q
end
local keys=q.keys
if not q.done and not q.unpackAt and not q.poll then
local blocks=q.blocks or self.blocks
local last=math.min(q.cursor+5,#blocks)
for i=q.cursor,last do
local b=blocks[i]
if b[filter]==0 or(family or rank)and b.Gang==0 then continue end
for start,uid,g,status,owner,name,role,stop in b.data:gmatch("()~(%d+)|([GCA])([SMWDPRX])|%d+|%d+|([^|]+)|([^|]+)|([^~]+)()")do
if active then
if status=="D" or not q.ids[tonumber(uid)]then continue end
elseif filter~="All" and category[g]~=filter and not(filter=="Dead" and status=="D")then continue end
if family and owner~=family then continue end
if role=="Soldier" or role=="Second" then role="Member" end
if rank and role~=rank then continue end
local key=""
if sort==2 then
if self.personalName and g~="A" then name=self.personalName(tonumber(uid),name)end
key=name:lower()
elseif sort==3 then key=if C.groups[owner]then C.groups[owner].label:lower()else "z"..owner
elseif sort==4 then key=ordinals[role]or "Z" end
if q.stream then q.stream.add(key,uid)
elseif self.reserve then
table.insert(keys,if sort==1 then tonumber(uid)else key..string.pack(">BI4d",1,#keys,tonumber(uid)))
else
local prefix=if sort==1 then "" else key..string.format("\001%05d",#keys)
table.insert(keys,prefix..b.data:sub(start,stop-1))
end
end
end
q.cursor=last+1
if last<#blocks then return{},0,true end
if q.stream then
q.stream.finish()
q.poll=true
else
if sort~=1 then table.sort(keys)end
if self.reserve and sort~=1 then q.unpackAt=1 else q.done=true end
end
end
if q.unpackAt then
local last=math.min(#keys,q.unpackAt+2047)
for i=q.unpackAt,last do keys[i]=string.unpack(">d",keys[i],-8)end
q.unpackAt=last+1
if last<#keys then return{},0,true end
q.done=true q.unpackAt=nil
end
local total,origin=#keys,1
if q.stream then
keys,total,origin=q.stream.page(first,limit)
if not keys then return{},0,true end
q.done=true
end
local rows={}
local visible=if self.reserve and limit<=24 then{}else nil
for n=first,math.min(total,first+limit-1)do
local key=keys[n-origin+1]
local row
if self.reserve then
row=(q.visible and q.visible[key])or self:lookup(key)
if row and visible then
visible[key]=row
row=table.clone(row)
end
else
local start=key:find("~",1,true)
row=decode(key:sub(start),self.personalName)
end
if row then table.insert(rows,row)end
end
q.visible=visible
return rows,total,false
end

function Journal:lookup(uid)
local b=self.index[uid]
if not b then return end
local start=b.data:find(string.format("~%.0f|",uid),1,true)
if not start then return end
local stop=b.data:find("~",start+1,true)or#b.data+1
return(decode(b.data:sub(start,stop-1),self.personalName))
end
function Journal:introductions(limit)
local rows={}
for _,b in ipairs(self.blocks)do
if b.MetLocal==0 then continue end
for line in b.data:gmatch("~%d+|CM|[^~]+")do
local r=decode(line,self.personalName)
if r and r.role=="Local" then
table.insert(rows,r)
if#rows>=limit then return rows end
end
end
end
return rows
end
function Journal:page(filter,first,limit)
local rows,total={},0
local skip=math.max(0,math.floor(first or 1)-1)
limit=math.clamp(math.floor(limit or 10),0,MAX)
for _,b in ipairs(self.blocks)do
local n=b[filter]
if type(n)~="number" then return{},0 end
total+=n
if skip>=n then skip-=n
elseif#rows<limit then
for start,g,status,stop in b.data:gmatch("()~%d+|([GCA])([SMWDPRX])|[^~]*()")do
if filter=="All" or category[g]==filter or(filter=="Dead" and status=="D")then
if skip>0 then skip-=1
else
local row=decode(b.data:sub(start,stop-1),self.personalName)
if row then table.insert(rows,row)end
if#rows>=limit then break end
end
end
end
skip=0
end
end
return rows,total
end

function Journal:detail(uid,write)
local r=self.byId[uid]
if self.pending and not r and not self.locked and not self.misses[uid]then
r=self.pending[uid]or self.storage.get("injury."..uid)
if r then
assert(r.uid==uid)
self.byId[uid]=r
table.insert(self.entries,r)
else
if(self.missCount or 0)>=256 then table.clear(self.misses)self.missCount=0 end
self.misses[uid]=true self.missCount=(self.missCount or 0)+1
end
end
if self.pending and r and not write and#self.entries>128 then
self.byId[table.remove(self.entries,1).uid]=nil
end
if not write or self.locked then return r or(if write then{}else nil)end
if r then table.remove(self.entries,table.find(self.entries,r))
else r={uid=uid}self.byId[uid]=r end
table.insert(self.entries,1,r)
if self.pending then self.pending[uid]=r self.misses[uid]=nil end
if#self.entries>96 then self.byId[table.remove(self.entries).uid]=nil end
self.reportsDirty=true
return r
end
function Journal:save(part)
if self.locked or self.loading then return false end
if self.storage.native then return self.reader.writePeople(self)end
if self.reportsDirty and part~=3 then
local ok,done=pcall(self.storage.set,"encounterReports",self.entries)
if ok and done then self.reportsDirty=false else self.log("Report save deferred.")end
end
if part==2 or not self.dirty then return true end
local values={}
for i,b in ipairs(self.blocks)do
if self.storage.budget and b.source~=b.data then
b.source,b.disk=b.data,fold(b.data)
end
values[i]=b.disk or b.data
end
local ok,stored=pcall(self.storage.set,self.key,values)
if not ok or not stored then
if not self.warned then self.log("Journal save deferred. Records remain in memory.")end
self.warned=true
return false
end
self.dirty,self.warned=false,false
return true
end
return Journal
end)()

local GivenNames=Extended.given

local Pointer=(function()
local P={}
function P.new(hub)
return{x=if hub then 800 else 720,y=450,free=false,hits={},zoom=0}
end
function P.register(v)
local p=v.pointer
if not p then return end
table.clear(p.hits)
if v.canvas then
local c=v.canvas
if not c.active then v.hit=nil return end
local q=c.states[c.focus].pointer
local hits=q.hits
table.clear(hits)
local pool=q.hitPool or{}
q.hitPool=pool
v.hit=function(id,x,y,w,h,region)
if region~=c.focus or w<=0 or h<=0 then return end
local a,b=P.localPoint(c,region,x+w*.5,y+h*.5)
local n=#hits+1
local hit=pool[n]
if not hit then
hit={id=id,x=0,y=0,w=0,h=0}
if n<=160 then pool[n]=hit end
end
hit.id,hit.x,hit.y,hit.w,hit.h=id,a,b,w/(2*c.z),h/(2*c.z)
hits[n]=hit
end
return
end
v.hit=function(id,x,y,w,h)
if w<=0 or h<=0 then return end
table.insert(p.hits,{id=id,x=x+w/2,y=y+h/2,w=w/2,h=h/2})
if id==p.focus and not p.free then
p.x,p.y,p.hover=x+w/2,y+h/2,id
end
end
end
local function hit(p)
local nextId,dist
for _,a in ipairs(p.hits)do
local x,y=math.abs(p.x-a.x),math.abs(p.y-a.y)
if x<=a.w and y<=a.h then
local score=x*x+y*y
if not dist or score<=dist then nextId,dist=a.id,score end
end
end
return nextId
end
function P.snap(p,dx,dy)
local best,score
for _,a in ipairs(p.hits)do
local x,y=a.x-p.x,a.y-p.y
local along,across=dx*x+dy*y,math.abs(dx*y-dy*x)
if along<3 or a.id==p.hover then continue end
local weight=along+across*1.7+across*across/along
if not score or weight<score then best,score=a,weight end
end
if best then
p.focus,p.hover,p.x,p.y=best.id,best.id,best.x,best.y
return true
end
return false
end
P.regions={
[1]={x=-1510,y=-1140},[3]={x=-1510,y=0},[4]={x=-1510,y=1140},
[5]={x=1510,y=-1140},[6]={x=1510,y=0},[7]={x=1510,y=1140},
}
P.hub={}
for id,r in pairs(P.regions)do
P.hub[id]={x=350*math.sign(r.x),y=236*math.sign(r.y)}
end
local home=1.055
function P.home(c)return not c.active end
function P.canvas()
local p=P.new(true)
p.free=true
return{x=0,y=0,z=home,goal=home,pointer=p,states={},views={}}
end
function P.screen(c,id,x,y)return x+80,y end
function P.localPoint(c,id,x,y)return x-80,y end
function P.out(c)c.out=true end
local function target(p)
local x,y=(p.x-800)/home,(p.y-450)/home
for id,tag in pairs(P.hub)do
if math.abs(x-tag.x)<=131 and math.abs(y-tag.y)<=64 then return id end
local reach=x*math.sign(tag.x)
if reach>465 and reach<=663 then
local rise=if tag.y==0 then -12*math.sign(tag.x)else math.sign(tag.y)*137
local path=tag.y+rise*math.clamp((reach-476)/150,0,1)
if math.abs(y-path)<(if reach>=548 then 65 else 38)then return id end
end
end
return nil
end
function P.select(c,id)
local p=c.pointer
local r=P.regions[id]
local last=c.focus
table.clear(c.views)
c.out,c.dragOwner,c.peopleGrab,c.slider,c.mapStep,c.crewStep,c.scroll,c.back=nil,nil,nil,nil,nil,nil,nil,nil
c.x,c.y=if r then r.x else 0,if r then r.y else 0
c.z=if r then 1 else home
c.goal=c.z
c.active=r~=nil
if r then
c.focus=id
local q=c.states[id].pointer
q.x,q.y=P.localPoint(c,id,p.x,p.y)
q.free,q.click,q.hover,q.request,q.drag,q.grip=p.free,false,nil,nil,false,false
q.zoom,q.wheel,q.dragX,q.dragY=0,0,0,0
q.newsGrab,q.newsWheel=nil,nil
p.hover=nil
else
if not p.free and last then
local tag=P.hub[last]
p.x,p.y=800+tag.x*home,450+tag.y*home
end
c.focus=target(p)
p.hover=if c.focus then "hub:"..c.focus else nil
end
end
local function point(c,id,x,y)
local p=c.pointer
p.x,p.y=P.screen(c,id,x,y)
p.x,p.y=math.clamp(p.x,1,1599),math.clamp(p.y,1,899)
p.free=false
end
function P.peopleList(find)
local rules=if find.col then(if find.enabled then 4 else 2)else 0
return{count=16-rules,step=42,x=416,y=148+42*rules,h=(16-rules)*42}
end
function P.peopleRange(list,first,total)
local range=total-list.count
if range<=0 then return end
list.range=range
list.size=math.max(39,list.h*list.count/total)
list.thumb=(list.h-list.size)*(first-1)/range
end
function P.scrollPeople(list,y,grab)
if not list or not list.thumb then return end
local f=(y-list.y-(grab or list.size*.5))/(list.h-list.size)
return math.round(math.clamp(f,0,1)*list.range)+1
end
function P.navigate(c,dt,dx,dy,move)
local p=c.pointer
local tap=dx~=0 or dy~=0
if not c.active then
local id=target(p)
if tap then
id=move(id or 0,dx,dy)
local tag=P.hub[id]
p.x,p.y,p.free=800+tag.x*home,450+tag.y*home,false
end
local changed=c.focus~=id
c.focus=id
local switch=p.free and p.x>=570 and p.x<=1030 and p.y>=131 and p.y<=191
p.hover=if switch then "layout" elseif id then "hub:"..id else nil
return 0,changed,0,0
end
local id=c.focus
local step=0
local cam=id==4 and c.states[4].explore
if p.zoom~=0 and cam and not c.states[4].timeline and not c.states[4].team then
local x,y=P.localPoint(c,4,p.x,p.y)
if x>=446 and x<=1068 and y>=39 and y<=832 and((p.zoom<0 and cam.z>1)or(p.zoom>0 and cam.z<8))then
if(c.mapStep or 0)*p.zoom<0 then c.mapStep=nil end
c.mapStep=(c.mapStep or 0)+p.zoom
if math.abs(c.mapStep)>=.95 then step=math.sign(c.mapStep)c.mapStep-=step end
p.zoom=0
end
else c.mapStep=nil end
local t=id==3 and c.states[3].crewWall
local inside=false
if t and(t.rosterVisible or t.chronicle)and not c.out then
local x,y=P.localPoint(c,3,p.x,p.y)
inside=x>=316 and x<=1120 and y>=114 and y<=552
end
local list=c.views[5]and c.views[5].list
if id==7 and p.start then
local u=c.states[7].pointer
local x,y=P.localPoint(c,7,p.x,p.y)
for _,h in ipairs(u.hits)do
if math.abs(x-h.x)<=h.w and math.abs(y-h.y)<=h.h then
c.slider=tonumber(h.id:match("^range:(%d+)$"))
break
end
end
end
if c.slider then c.dragOwner=7 p.zoom=0
elseif not p.drag then c.dragOwner=nil c.peopleGrab=nil
elseif c.dragOwner==nil then
local x,y=P.localPoint(c,3,p.x-(p.dragX or 0),p.y-(p.dragY or 0))
c.dragOwner=if t and t.rosterVisible and(t.rosterZoom or 1)>1 and x>=316 and x<=1120 and y>=114 and y<=552 then 3 else 0
if cam and cam.z>1 and not c.states[4].timeline and not c.states[4].team and not c.states[4].raidOrder
and x>=452 and x<=1060 and y>=61 and y<=821 then c.dragOwner=4 end
if c.active and c.focus==5 and list and list.thumb then
local px,py=P.localPoint(c,5,p.x-(p.dragX or 0),p.y-(p.dragY or 0))
if math.abs(px-list.x)<=20 and py>=list.y and py<=list.y+list.h then
local offset=py-list.y-list.thumb
c.peopleGrab=if offset>=0 and offset<=list.size then offset else list.size*.5
c.dragOwner=5
end
end
end
local inner=c.dragOwner==3 or c.dragOwner==4 or c.dragOwner==5 or c.slider~=nil
if inside and p.zoom~=0 and(t.chronicle or(p.zoom<0 and(t.rosterZoom or 1)>1)or
(p.zoom>0 and(t.rosterZoom or 1)<(t.rosterMax or 1)))then
if(c.crewStep or 0)*p.zoom<0 then c.crewStep=nil end
c.crewStep=(c.crewStep or 0)+p.zoom
if math.abs(c.crewStep)>=.95 then step=math.sign(c.crewStep)c.crewStep-=step end
p.zoom=0
elseif not inside then c.crewStep=nil end
local changed=p.start or p.grip or p.drag or p.click or step~=0 or c.slider~=nil
if(id==1 or id==5)and p.zoom~=0 and not tap then
if(c.scroll or 0)*p.zoom<0 then c.scroll=nil end
c.scroll=(c.scroll or 0)+p.zoom
if math.abs(c.scroll)>=.95 then dy=-math.sign(c.scroll)c.scroll+=dy end
end
local q=c.states[id].pointer
q.x,q.y=P.localPoint(c,id,p.x,p.y)
q.click=p.click and not p.drag
q.start,q.drag,q.wheel=p.start,p.drag,if id==6 then p.zoom else 0
q.slider,q.grip=c.slider,p.grip
if c.slider and not p.grip then c.slider=nil changed=true end
q.moved=p.moved q.free=p.free
q.zoom=if id==4 or id==3 then step else 0
q.dragX=if inner then(p.dragX or 0)/c.z else 0
q.dragY=if inner then(p.dragY or 0)/c.z else 0
q.peopleFirst=if c.dragOwner==5 then P.scrollPeople(list,q.y,c.peopleGrab)else nil
if id==5 and not tap and dy~=0 and list and list.range and not c.states[id].findCol and not c.states[id].memoryAt then
q.peopleFirst=math.clamp((c.states[id].first or 1)+dy,1,1+list.range)
dy=0
end
q.focus=nil q.request=tap
local hot=if not p.drag and p.y<900 then hit(q)else nil
local previous=q.hover
q.hover=if p.free or tap or hot==q.hover then hot else nil
if q.hover~=previous then changed=true end
p.hover=q.hover
c.back=p.x<=75 and math.abs(p.y-451)<=49
return id,changed,dx,dy
end
function P.commit(c,id)
local q=c.states[id].pointer
if not q.request then return end
q.request=nil
if q.focus then
for _,a in ipairs(q.hits)do
if a.id==q.focus then q.x,q.y,q.hover=a.x,a.y,a.id break end
end
end
point(c,id,q.x,q.y)
c.pointer.hover=q.hover
end
function P.open(vise)
local event,input=vise.events,vise.input
local previous,latest,active
local press,clock
local wait,mx,my,wheel=0,0,0,0
local t={}
if event and event.on and event.emit then
event.on("inperpetuity.wall.pointer",function(d)
if not active or type(d)~="table" then return end
for _,k in ipairs({"w","h","x","y","dx","dy","wheel"})do
if type(d[k])~="number" or d[k]~=d[k]then return end
end
if d.w<320 or d.h<200 then return end
latest=d mx+=d.dx my+=d.dy wheel+=d.wheel
end)
end
function t.close()
if active and event and event.emit then pcall(event.emit,"inperpetuity.wall.watch",{active=false})end
active=nil previous=nil latest=nil wait=0 mx=0 my=0 wheel=0 press=nil clock=nil
end
function t.sample(ui,pad,dt,pressed)
local p=ui.pointer
local wasFree,wasPad=p.free,ui.gamepad
if vise.perf and vise.perf.now_ms then
local now=vise.perf.now_ms()
if dt<=0 and clock then
dt=math.clamp((now-clock)/1000,0,.05)
if dt>0 and pad.listen then pad.listen(true,dt)end
end
clock=now
end
p.elapsed=dt
active=true wait-=dt
if event and event.emit and wait<=0 then
pcall(event.emit,"inperpetuity.wall.watch",{active=true})
wait=.4
end
local x=if pressed("LEFT","DPAD_LEFT")then -1 elseif pressed("RIGHT","DPAD_RIGHT")then 1 else 0
local y=if pressed("UP","DPAD_UP")then -1 elseif pressed("DOWN","DPAD_DOWN")then 1 else 0
local canvas=ui.canvas~=nil and ui.canvas~=false
local sx,sy=pad.pointer(canvas)
local span=if canvas or ui.tabs then 1600 else 1440
local speed=math.min(.05,dt)*1120
local mouse=latest
local changed=mouse and previous and(mouse.x~=previous.x or mouse.y~=previous.y)
local click=input.just_pressed("LMB")
local down=canvas and input.is_down and input.is_down("LMB")
local axis=canvas and pad.zoomAxis and pad.zoomAxis()or 0
p.stickZoom=axis~=0
p.wheelMoved=wheel~=0
p.zoom=if canvas and pad.zoomAxis then axis*6*math.min(dt,.08)else pad.mapZoom(dt,not ui.explore)
if wheel~=0 then p.zoom=if canvas then wheel else math.sign(wheel)wheel=0
elseif input.just_pressed("PLUS")or input.just_pressed("ADD")then p.zoom=1
elseif input.just_pressed("MINUS")or input.just_pressed("SUBTRACT")then p.zoom=-1 end
p.mouseMoved=false p.stickMoved=false p.drag=false p.dragX=0 p.dragY=0
local dx,dy=0,0
if mouse then
local k=math.min(mouse.w/1600,mouse.h/900)
if mx~=0 or my~=0 then dx,dy=mx/k,my/k
elseif not mouse.relative and changed then
if not canvas then
dx=span/2+(mouse.x-mouse.w/2)/k-p.x
dy=450+(mouse.y-mouse.h/2)/k-p.y
elseif mouse.x~=math.floor(mouse.w/2)or mouse.y~=math.floor(mouse.h/2)then
dx,dy=(mouse.x-previous.x)/k,(mouse.y-previous.y)/k
end
end
previous=mouse latest=nil
elseif not previous and pad.virtualCursor then
local vx,vy=pad.virtualCursor()
dx,dy=vx*speed,vy*speed
end
mx,my=0,0
p.click=click
p.grip=canvas and down
p.start=p.grip and not press
if canvas and(down or press)then
press=press or{x=0,y=0}
press.x+=dx press.y+=dy
if press.x^2+press.y^2>=16 then press.drag=true end
p.click=not down and not press.drag
if press.drag then
p.drag=down or dx~=0 or dy~=0
p.dragX,p.dragY=dx,dy
end
if not down then press=nil end
else press=nil end
if x~=0 or y~=0 then
p.free=false p.focus=nil
elseif dx~=0 or dy~=0 then
p.x+=dx p.y+=dy
p.mouseMoved=true ui.gamepad=false
elseif speed>0 and(sx~=0 or sy~=0)then
p.x+=sx*speed p.y+=sy*speed
p.stickMoved=true ui.gamepad=true
end
local moved=p.mouseMoved or p.stickMoved
if moved or p.click then
p.free=true p.focus=nil
p.x=math.clamp(p.x,1,span-1)p.y=math.clamp(p.y,1,899)
end
if p.click or p.wheelMoved then ui.gamepad=false
elseif p.stickZoom then ui.gamepad=true end
p.moved=moved
if p.free and not canvas then p.hover=hit(p)end
if p.click or p.zoom~=0 or moved and(not canvas or not wasFree or wasPad~=ui.gamepad or ui.explore)then ui.changed=true end
return x,y,pressed("ENTER","A")or p.click,pressed("BACKSPACE","B")or pressed("RMB")
end
return t
end
function P.interview(bridge,t,ui,pad,dt,pressed)
if not t.pointer then
t.pointer=P.new(false)
t.pointer.y=608
end
local p=t.pointer
t.changed=false t.gamepad=ui.gamepad
local _,dy,enter,back=bridge.sample(t,pad,dt,pressed)
if t.changed then ui.changed=true end
ui.gamepad=t.gamepad
if p.wheelMoved and dy==0 then dy=-math.sign(p.zoom)p.free=false end
local row=p.free and p.hover and tonumber(p.hover:match(if t.sub then "^tactic:(%d+)$" else "^ask:(%d+)$"))
local index=t.sub or t.row
if row and(p.moved or enter)then
if row~=index then t.confirmMercy=nil end
if t.sub then t.sub=row else t.row=row end
elseif p.click or(enter and p.free and t.gamepad)then enter=false end
return dy,enter,back
end
local function strokes(ui,p,sw,sh,x,y,k)
if p.drag then
local shape={-8,9,-12,3,-12,-5,-9,-7,-6,-6,-5,-10,-2,-11,1,-9,4,-10,7,-8,8,-6,11,-5,12,-2,11,4,8,9,8,12,-7,12,-8,9}
for i=1,2 do
local c=if i==1 then{.07,.04,.04}else{1,.93,.76}
local function stroke(a,b,u,d)
ui.draw_line(math.clamp(x+a*k,0,sw),math.clamp(y+b*k,0,sh),math.clamp(x+u*k,0,sw),math.clamp(y+d*k,0,sh),
c[1],c[2],c[3],1,k*(if i==1 then 5 else 2.5))
end
for j=3,#shape,2 do stroke(shape[j-2],shape[j-1],shape[j],shape[j+1])end
stroke(-6,-6,-6,-1)stroke(1,-9,1,-2)stroke(7,-7,7,-1)
stroke(-11,1,-5,-1)stroke(-5,-1,-1,3)stroke(-1,3,-5,5)
end
return
end
local color=if p.hover then{1,.85,.34}else{1,.97,.91}
for i=1,2 do
local c=if i==1 then{.02,.022,.025}else color
local weight=(if i==1 then 6 else 2.8)*k
for j=0,3 do
local a=j*math.pi/2+.16
for q=1,4 do
local b=a+.28
local u,v=x+k*12*math.cos(a),y+k*12*math.sin(a)
local q,r=x+k*12*math.cos(b),y+k*12*math.sin(b)
if math.min(u,q)>=0 and math.max(u,q)<=sw and math.min(v,r)>=0 and math.max(v,r)<=sh then
ui.draw_line(u,v,q,r,c[1],c[2],c[3],1,weight)
end
a=b
end
end
ui.draw_rect(math.clamp(x-weight/2,0,sw-weight),math.clamp(y-weight/2,0,sh-weight),weight,weight,c[1],c[2],c[3],1,weight/2)
end
end

local sprite,current,images=nil,nil,{}
function P.release(ui)
if sprite then pcall(ui.canvas_destroy,sprite)end
sprite,current=nil,nil
end
local function raster(drag)
local pixels=buffer.create(64*64*4)
local function segment(x,y,u,v,r,g,b,_,weight)
local radius=weight*.5
local dx,dy=u-x,v-y
local len=dx*dx+dy*dy
local dark=r<.5
local color=math.round(r*255)+256*math.round(g*255)+65536*math.round(b*255)
local top=math.max(0,math.floor(math.min(y,v)-radius))
local bottom=math.min(63,math.ceil(math.max(y,v)+radius))
local left=math.max(0,math.floor(math.min(x,u)-radius))
local right=math.min(63,math.ceil(math.max(x,u)+radius))
for j=top,bottom do
local py=j+.5-y
for i=left,right do
local px=i+.5-x
local t=if len==0 then 0 else math.clamp((px*dx+py*dy)/len,0,1)
local d=radius+.5-math.sqrt((px-t*dx)^2+(py-t*dy)^2)
if d>0 then
local offset=4*(j*64+i)
local a=math.min(255,math.round(d*255))
if dark then
if a>buffer.readu8(pixels,offset+3)then buffer.writeu32(pixels,offset,color+16777216*a)end
elseif a>buffer.readu8(pixels,offset)then
buffer.writeu32(pixels,offset,4278190080+a*65793)
end
end
end
end
end
strokes({draw_line=segment,draw_rect=function(x,y,w,h,r,g,b)
segment(x+w/2,y+h/2,x+w/2,y+h/2,r,g,b,1,w)
end},{drag=drag},64,64,32,32,2)
return pixels
end
local function drawSprite(ui,p,x,y,k)
if not sprite then
local handle=ui.canvas_create(64,64)
if type(handle)~="number" or handle<=0 then return false end
sprite=handle
end
local drag=not not p.drag
if current~=drag then
if not images[drag]then images[drag]=raster(drag)end
if not ui.canvas_update(sprite,images[drag])then return false end
current=drag
end
local g=if drag then .93 elseif p.hover then .85 else .97
local b=if drag then .76 elseif p.hover then .34 else .91
return ui.canvas_draw(sprite,x-16*k,y-16*k,32*k,32*k,1,g,b,1)
end
function P.draw(ui,v)
local p=v.pointer
if not p or(not v.open and not(v.talk and p.free))or v.live and v.live.show then return end
if not v.canvas and not p.free and not v.explore and(#p.hits==0 or(v.tabs and not v.aimed))then return end
local sw,sh=ui.viewport_size()
local k=math.min(sw/1600,sh/900)
local x=sw/2+(p.x-(if v.canvas or v.tabs then 800 else 720))*k
local y=sh/2+(p.y-450)*k
if v.inbox or(v.canvas and v.canvas.active and v.canvas.focus==1)then
if sprite then P.release(ui)end
return strokes(ui,p,sw,sh,x,y,k)
end
if sprite~=false and ui.canvas_create and ui.canvas_update and ui.canvas_draw and ui.canvas_destroy
and x>=16*k and y>=16*k and x<=sw-16*k and y<=sh-16*k then
local ok,shown=pcall(drawSprite,ui,p,x,y,k)
if ok and shown then return end
P.release(ui)
sprite=false
end
strokes(ui,p,sw,sh,x,y,k)
end
return P
end)()

local WallOptions=(function()
local O={}
local sandbox=if Extended then Extended.sandbox else require("./sandbox")
local tabs={"Gameplay","Display","Alerts & jobs","System","Sandbox"}
local groups={{},{23,2,30,31,3,4,5,6,7,8,13,21},{9,10,11,12,14,20,24,25,26,27},{15,16,17,18,19,22,28},{}}
for i=1,sandbox.count do groups[5][i]=i end
for i=1,18 do groups[1][i]=i end
function O.cancel(ui)
ui.setting=nil ui.binding=nil ui.bindError=nil ui.direct=nil ui.optionError=nil
ui.restartConfirm=nil ui.radioError=nil ui.featureError=nil
end
local function category(ui,n)
O.cancel(ui)
ui.category=n ui.features=if n==1 then 1 else nil
ui.option=groups[n][1]ui.atTab=true
end
local start,length=830,500
function O.input(ui,dx,dy,enter)
local p=ui.pointer
local id=if p.free then p.hover or "" else ""
local tab=tonumber(id:match("^cat:(%d+)$"))
local row=tonumber(id:match("^opt:(%d+)$"))
if enter and tab then category(ui,tab)return 0,0,false end
local n=ui.category
local rows=groups[n]
local k=ui.features or ui.option
local slider=p.slider or(enter and tonumber(id:match("^range:(%d+)$")))
if slider and slider==k and n==2 then
ui.direct={fraction=math.clamp((p.x-start)/length,0,1),drag=p.grip}
ui.atTab=nil ui.changed=true
return 0,0,false
end
if enter and not ui.features then
local field,i=id:match("^value:(%d+):(%d+)$")
local browse=tonumber(id:match("^source:(%d+)$"))
if(field and tonumber(field)==k)or(browse and k==19)then
ui.direct={index=browse or tonumber(i),browse=browse}
ui.atTab=nil
return 0,0,false
end
if id=="choice:confirm" and k==19 and ui.setting and ui.setting.confirm then return 0,0,true end
end
if ui.setting and dy==0 and not(enter and row and row~=k)then
return dx,0,enter and not p.free
end
if dx~=0 then
category(ui,math.clamp(n+dx,1,#tabs))
return 0,0,false
elseif ui.atTab and not p.free then
if dy>0 or enter then ui.atTab=nil end
return 0,0,false
elseif dy~=0 then
O.cancel(ui)
local j=(table.find(rows,k)or 1)+dy
if j<=0 then ui.atTab=true return 0,0,false end
row=rows[math.min(#rows,j)]
elseif p.free and not row then return 0,0,false end
if row and table.find(rows,row)then
ui.atTab=nil
if row~=k then O.cancel(ui)end
if ui.features then ui.features=row else ui.option=row end
end
return 0,0,enter
end
function O.view(ui,v)
v.category=ui.category or 1 v.atTab=ui.atTab
v.radioError=ui.radioError
if not ui.pointer.free then
ui.pointer.focus=if ui.atTab then "cat:"..v.category elseif v.confirm then "choice:confirm"
elseif ui.setting and v.choices then "value:"..v.selected..":"..v.index else "opt:"..v.selected
end
end
local mint,pale,white,amber={.14,1,.66},{.75,.91,.84},{1,.98,.91},{1,.78,.25}
function O.draw(v,line,label,face,paragraph,image,control,dot,preview)
if not v.settings or not v.category then return false end
if not image("tag5",21,38,255,106,1,mint)then label("Options",15,68,250,mint,face(46,3))end
local hover=v.pointer and v.pointer.hover
for i,title in ipairs(tabs)do
local x=277+(i-1)*229
local id="cat:"..i
v.hit(id,x,59,224,85)
local active=i==v.category
local size=if i==3 then 26 else 32
label(title,x,78+(39-size)*.5,224,if hover==id then amber elseif active then mint else white,face(size,3),.5)
if active then line(x+25,132,x+200,124,mint,5)end
if hover==id then line(x+53,136,x+183,131,amber,3)end
end
local group=groups[v.category]
local step=math.min(64,621/#group)
local value=({415,441,485,427,488})[v.category]
local edge=({556,749,703,736,731})[v.category]
local keyFont=face(if v.category==2 or v.category==3 or v.category==5 then 24 else 26,true)
for j,i in ipairs(group)do
local y=178+(j-1)*step
local item=v.settings[i]
if not item then continue end
local active=i==v.selected and not v.atTab
local bottom=y+15+step/2
v.hit("opt:"..i,28,bottom-step,edge-28,step)
local over=hover=="opt:"..i
local shade=if active and v.editing or over and not active then amber else mint
if active then
line(32,y+7,44,y+15,shade,4)line(44,y+15,33,y+23,shade,4)
line(54,bottom-1,edge-9,bottom-3,shade,3)
line(value-15,bottom-1,edge-2,bottom-5,shade,2,.8)
else
line(60,bottom-1,edge-10,bottom-2,if over then amber else pale,1.4,if over then 1 else .34)
end
label(item[1],62,y,value-80,if active or over then shade else white,keyFont)
local toggle=(v.sandbox and i<sandbox.count)or v.category==1 or(v.category==3 and i~=25)or v.category==2 and(i==2 or i==13 or i==21 or i==30 or i==31)
if dot and toggle then
local on=item[2]=="On" or item[2]=="Known sites" or item[2]=="Nearby or tracked" or item[2]=="Discovered only"
local ink=if over then amber elseif on then mint else pale
line(value+10,y+15,value+37,y+15,ink,6,.65)
dot(value+(if on then 37 else 10),y+15,10,ink)
label(item[2],value+57,y+3,edge-value-60,if active then shade else pale,face(20))
else label(item[2],value,y+3,edge-value-9,if active then shade else pale,face(22))end
end
local item=v.settings[v.selected]
label(item[1],798,199,596,mint,face(33,3))
if v.choices or v.range or v.selected==19 then
paragraph(item[3]or "",800,255,588,white,face(21),27,7)
else paragraph(item[3]or "",800,273,548,white,face(24),34,8)end
if v.update then
local u=v.update
label("Installed",800,449,232,mint,face(22,true))
label(v.installed.." Alpha",1040,449,300,white,face(21),1)
label("Latest release",800,490,232,mint,face(22,true))
label(u.latest or "Unknown",1040,490,300,white,face(21),1)
if u.notes then
label("Release notes",800,555,522,mint,face(22,true))
paragraph(u.notes,800,598,539,white,face(20),25,8)
end
end
if v.optionError then
label("Could not save. Try again.",800,786,595,amber,face(23,true))
elseif v.featureNote or v.radioError then
paragraph(v.featureNote or "Could not save. Try again.",800,558,555,amber,face(21,true),29,3)
end
if v.binding then
label("Press a key",800,493,570,amber,face(38,3))
label("Esc to cancel",800,563,555,pale,face(23))
elseif v.bindError and v.selected==16 then
label("Could not save. Try again.",800,493,570,amber,face(25,true))
elseif v.range then
local k=v.selected
local id="range:"..k
local y,n=697,#v.range
local tip=start+length*(v.index-1)/(n-1)
local tone=if hover==id or v.editing then amber else mint
v.hit(id,start-22,y-35,length+44,70)
line(start,y,start+length,y,pale,4,.6)
if tip>start then line(start,y,tip,y,tone,6)end
local unit=if k==6 then " m" elseif k==8 then "" else "%"
for i,value in ipairs(v.range)do
local x=start+length*(i-1)/(n-1)
line(x,y-10,x,y+10,if i<=v.index then tone else pale,2)
if i==1 or i==n or k==6 or i==v.index then
local s=(if k==8 and value>0 then "+" else "")..value..unit
label(s,x-51,y+22,102,if i==v.index then tone else pale,face(19,i==v.index),.5)
end
end
dot(tip,y,13,tone)dot(tip,y,6,white)
elseif v.choices then
local n=#v.choices
local first=1+math.floor((v.index-1)/6)*6
for i=first,math.min(first+5,n)do
local x=800+(i-first)%2*300
local y=455+math.floor((i-first)/2)*52
local id="value:"..v.selected..":"..i
local ink=if hover==id then amber elseif i==v.index then mint else pale
v.hit(id,x,y-9,294,47)
if dot then
dot(x+13,y+13,10,ink)dot(x+13,y+13,7,{.02,.08,.07})
if i==v.index then dot(x+13,y+13,5,ink)end
end
label(v.choices[i],x+33,y,260,ink,face(26,2),0,v.selected==18)
end
if v.selected==19 then
local function source(id,s,x)
v.hit(id,x,612,262,47)
label(s,x,618,262,if hover==id then amber else pale,face(23,true),.5)
end
if first>1 then source("source:"..(first-1),"Previous",803)end
if first+5<n then source("source:"..(first+6),"Next",1100)end
if v.confirm and not v.problem then
v.hit("choice:confirm",841,670,491,67)
label("Confirm",841,681,491,if hover=="choice:confirm" then amber else mint,face(35,3),.5)
end
end
end
if preview and v.category==2 and v.selected>=3 and v.selected<=8 then
label("Preview",799,if v.range then 458 else 566,372,white,face(25,3))
preview(1080,if v.range then 628 else 742)
end
control(24,848,342,if v.buttons then v.buttons.back else "Backspace",v.back or "Wall",mint)
control(374,848,336,"Left / Right",if v.editing then "Change" else "Category",mint)
control(718,848,332,"Up / Down","Setting",mint)
control(1074,848,320,if v.buttons then v.buttons.accept else "Enter",v.primary or "Select",mint,1)
return true
end
return O
end)()

local Yard=(function()
local Yard={}
local cream={1,.944,.814}
local black={.023,.033,.063}
local tints={[1]={1,.39,.285},[3]={1,.24,.59},[4]={1,.76,.09},[5]={.77,1,.12},[6]={1,.916,.76},[7]={.11,1,.71}}
local tags={[1]="tag0",[3]="tag1",[4]="tag2",[5]="tag3",[6]="tag4",[7]="tag5"}
local route={
[0]={3,6,1,7},[1]={1,5,1,3},[3]={3,6,1,4},[4]={4,7,3,4},
[5]={1,5,5,6},[6]={3,6,5,7},[7]={4,7,6,7},
}
function Yard.move(id,dx,dy)
if dx~=0 and dy<0 then return if dx<0 then 1 else 5 end
if dx~=0 and dy>0 then return if dx<0 then 4 else 7 end
if dx==0 and dy==0 then return id end
return(route[id]or route[0])[if dy<0 then 3 elseif dy>0 then 4 elseif dx<0 then 1 else 2]
end
local ratio={[1]=.479,[3]=.480,[4]=.452,[5]=.427,[6]=.399,[7]=.416}
local places={[1]={302,157,465},[3]={302,426,459},[4]={302,684,443},
[5]={1298,157,455},[6]={1298,426,434},[7]={1298,684,455}}
local spots={
[1]={{720,165}},
[2]={{244,420},{1196,420}},
[3]={{720,150},{1186,447},{254,447}},
[4]={{720,150},{1186,431},{720,707},{254,431}},
[6]={{277,177},{228,428},{277,681},{1163,177},{1212,428},{1163,681}},
[8]={{720,136},{1155,189},{1221,425},{1155,668},{720,732},{285,668},{219,425},{285,189}},
[11]={{720,131},{1083,149},{1220,296},{1218,477},{1149,651},{858,746},{440,737},{223,585},{208,426},{227,277},{337,145}},
}
function Yard.spots(n)
if not spots[n]then
local nodes={}
for i=1,n do
local a=(i-1)*2*math.pi/n
nodes[i]={720+501*math.sin(a),426-294*math.cos(a)}
end
spots[n]=nodes
end
return spots[n]
end
function Yard.aim(n,index,dx,dy,stick)
local nodes=Yard.spots(n)
local center=stick or not index or dx*dy~=0
local x,y=720,426
if not center then x,y=nodes[index][1],nodes[index][2]end
local best,selected=-math.huge,index or 1
for i,p in ipairs(nodes)do
local a,b=(p[1]-x)/510,(p[2]-y)/300
local d=math.sqrt(a*a+b*b)
local forward=a*dx+b*dy
if d==0 or forward<.025 then continue end
local score=forward/d-(if center then 0 else d*.31)
if stick and i==index then score+=.012 end
if score>best+.0000001 then best=score selected=i end
end
return selected
end
function Yard.color(id)return tints[id]or cream end
local function mark(image,label,face,id,name,cx,cy,w,col,opacity)
local h=w*ratio[id]
if not image(tags[id],cx-w/2,cy-h/2,w,h,.89*(opacity or 1))then
label(name,cx-w/2,cy-26,w,col,face(43,2),.5)
end
end
function Yard.home(v,tabs,order,rect,dot,line,label,face,image,left,top,W,H,crewTint,control)
local id=v.aimed and v.tab
local col=tints[id]or cream
local t=v.wallTime or 0
local phase=.5+.5*math.sin(t*4.25)
rect(left,top,W,H,black)
image("yard",left,top,W,H,1)
rect(left,top,W,H,black,0,.23)
image("king",540,130,520,520,.98)
image("shrimp",left+W-64,top+H-54,54,46,.9)
if v.hit then
for _,i in ipairs(order)do
local p=places[i]
v.hit("hub:"..i,p[1]-275,p[2]-122,550,244)
end
end
if id then
local p=places[id]
image("news-mark",p[1]-p[3]*.642,p[2]-p[3]*.31,p[3]*1.28,p[3]*.61,.66+.17*phase,col)
end
for _,n in ipairs(order)do
if n~=id then
local p=places[n]
mark(image,label,face,n,tabs[n],p[1],p[2],p[3],cream)
end
end
if id then
local p=places[id]
local w=p[3]
mark(image,label,face,id,tabs[id],p[1],p[2],w,col)
local x,y=p[1]-800,p[2]-437
local len=math.sqrt(x*x+y*y)
x/=len y/=len
local u,z=800+x*(149+phase*9),437+y*(149+phase*9)
for j=0,1 do
local c=if j==0 then black else cream
local a=if j==0 then 14 else 6
line(u-38*x,z-38*y,u,z,c,a)
line(u-x*15+y*13,z-y*15-x*13,u,z,c,a)
line(u-x*15-y*13,z-y*15+x*13,u,z,c,a)
end
for k=1,6 do dot(u-x*(40+k*7),z-y*(40+k*7),4-k*.48,cream)end
end
label("Perpetuity",568,53,464,cream,face(44,3),.5)
local event=v.conflict
if v.alert then label(v.alert,556,686,488,tints[1],face(24,3),.5)
elseif event then
label(event.attacker,565,658,320,tints[1],face(26,3))
label(event.time or "Live",890,658,138,cream,face(26,3),1)
label(event.place,562,699,476,cream,face(24,3),.5)
elseif v.crewLabel and v.crewLabel~="" and v.crewLabel~="Your crew" then
label(v.crewLabel,570,680,460,crewTint or tints[4],face(31,3),.5,true)
end
control(57,837,490,if v.pad then "Stick / D-pad" else "W A S D","Move",tints[4],.5,true)
control(555,837,490,if v.buttons then v.buttons.accept else "Enter","Open",tints[7],.5,true)
control(1053,837,490,if v.buttons then v.buttons.back else "Backspace","Close",tints[1],.5,true)
end
local function check(v)
if v.people then return if v.linkedHeadline then "News" else nil end
if v.news then return nil end
if v.inspect then return if v.selectHit then "Hit history" else "Inspect" end
if v.linkedHeadline then return "People" end
if v.team then return if v.team.cursor then nil else({"Recruit","Roster","Assignments","Name","Funds","Style"})[v.team.tab]end
if v.naming then return "Crew name" end
if v.legend then return "Map Key" end
if v.featureGroups then return "Gameplay" end
if v.tree then return "Family" end
if v.ops then return "Sites" end
if v.order then return "Orders" end
if v.inbox then return v.broker or "John Dog" end
if v.settings then return "System" end
if v.atlas then return if v.atlas.selectedSite then "Sites" else "Owners" end
return nil
end
local kana={
{{1,2,9,2,6,5},{5,4,4,7,2,9}},-- ア
{{9,1,5,4,1,6},{6,4,6,10}},-- イ
{{2,2,8,2},{5,2,5,8},{1,8,9,8}},-- エ
{{1,3,10,3},{7,0,7,9,5,9},{6,4,1,8}},-- オ
{{1,3,9,3,8,9,6,9},{5,0,4,6,1,9}},-- カ
{{1,3,9,2},{1,7,10,5},{4,0,6,10}},-- キ
{{4,1,1,5},{4,2,9,2,7,7,3,10}},-- ク
{{1,2,9,2,9,8,1,8}},-- コ
{{1,3,10,3},{3,1,3,6},{7,0,7,6,4,9}},-- サ
{{2,1,5,2},{1,4,4,5},{2,9,6,8,10,3}},-- シ
{{1,2,8,2,5,6,1,9},{6,5,10,9}},-- ス
{{4,1,1,5},{4,2,9,2,7,6,3,10},{3,4,6,6}},-- タ
{{2,1,8,1},{0,4,10,4},{6,4,5,8,3,10}},-- テ
{{3,0,3,10},{3,4,9,6}},-- ト
{{2,2,8,2},{1,8,9,8}},-- ニ
{{8,1,6,6,2,9}},-- ノ
{{4,2,3,6,0,9},{7,2,10,9}},-- ハ
{{2,1,8,2},{2,4,7,5},{1,8,9,10}},-- ミ
{{5,1,1,9,9,8},{7,5,10,10}},-- ム
{{8,1,6,6,1,10},{2,3,9,8}},-- メ
{{2,1,8,1},{0,5,10,5},{4,1,4,9,9,9}},-- モ
{{1,1,9,1,9,9,1,9},{2,5,9,5}},-- ヨ
{{2,1,2,6},{8,0,8,6,5,10}},-- リ
{{2,1,2,9,7,7,10,4}},-- レ
{{1,1,9,1,9,9,1,9,1,1}},-- ロ
{{1,2,4,4},{1,9,6,7,10,2}},-- ン
}
local head,mid,tail={.57,1,.81},{.125,.97,.58},{.08,.85,.56}
local rain,weights
local function strikes(scale)
local sets={scale=scale}
for n=0,2 do
local size=(1.58+n*.21)*scale
local glyphs={}
for i,glyph in ipairs(kana)do
local p=table.create(16)
for _,path in ipairs(glyph)do
for k=3,#path,2 do
local j=#p
p[j+1],p[j+2]=size*path[k-2],size*path[k-1]
p[j+3],p[j+4]=size*path[k],size*path[k+1]
end
end
glyphs[i]=p
end
sets[n]=glyphs
end
return sets
end
local function drizzle(t,left,top,W,H,line,image,ui,ox,oy,scale)
local draw=ui and ui.draw_line
if not draw then ox,oy,scale=0,0,1 end
if not rain or rain.scale~=scale then rain=strikes(scale)end
if not weights then
weights={}
for n=4,9 do
local values={}
for j=0,n-1 do values[j]=(1-j/n)^1.35 end
weights[n]=values
end
end
local thickness=math.max(1,2.15*scale)
local spark,trail=math.floor(t*4),math.floor(t*1.3)
local n=math.clamp(math.floor(W/81)+1,18,33)
local period=H+248
for i=1,n do
local x=left+W*((i-.64+((i*23)%27)/89)/n)
local speed=85+i*37%75
local travel=t*speed+(i*.618034%1)*period
local y=top+travel%period
local start=math.floor(travel/period)*11+i*13
local set=rain[i%3]
local count=4+(i*7)%6
local fadeByRow=weights[count]
local behindText=x>12 and x<548 or x>822 and x<1435
local px=ox+x*scale
for j=0,count-1 do
local b=y-j*27
if b<top+2 then break end
if b>top+H-25 then continue end
local quiet=(b>77 and b<786 and behindText)
or(b>790 and b<889)or(b<84 and x<720)
local strength=if quiet then .31 else .89
local fade=strength*fadeByRow[j]
if j==0 then image("code",x-23,b-23,66,66,.77*strength)end
local seed=start+j*(7+i)+(if j==0 then spark else trail)
local p=set[seed%#kana+1]
local color=if j==0 then head elseif j<3 then mid else tail
local py=oy+b*scale
if draw then
local r,g,blue=color[1],color[2],color[3]
for k=1,#p,4 do
draw(px+p[k],py+p[k+1],px+p[k+2],py+p[k+3],r,g,blue,fade,thickness)
end
else
for k=1,#p,4 do
line(px+p[k],py+p[k+1],px+p[k+2],py+p[k+3],color,2.15,fade)
end
end
end
end
end
local function pen(ox,oy,scale,count)
local p=table.create(count*7)
p.ox,p.oy,p.scale=ox,oy,scale
return p,function(x,y,u,v,c,width,fade)
local i=#p
p[i+1],p[i+2],p[i+3],p[i+4]=ox+x*scale,oy+y*scale,ox+u*scale,oy+v*scale
p[i+5],p[i+6],p[i+7]=c,width*scale,fade
end
end
local function strokes(p,line,draw,highlight,opacity)
if draw then
for i=1,#p,7 do
local c=p[i+4]or highlight
draw(p[i],p[i+1],p[i+2],p[i+3],c[1],c[2],c[3],p[i+6]or opacity,math.max(1,p[i+5]))
end
else
for i=1,#p,7 do
line(p[i],p[i+1],p[i+2],p[i+3],p[i+4]or highlight,p[i+5],p[i+6]or opacity)
end
end
end
local function outline(x,y,w,h,c,ox,oy,scale)
local p,line=pen(ox,oy,scale,34)
local path={-.026,.012,.24,-.006,.76,.004,1.014,-.01,
.996,.24,1.005,.61,.998,1.008,.74,.996,.32,1.003,
-.008,1.004,.004,.64,-.004,.26,.009,-.018,.156,-.006}
for i=3,#path,2 do
local a,b=x+w*path[i-2],y+h*path[i-1]
local u,v=x+w*path[i],y+h*path[i+1]
line(a,b,u,v,c,8+i%4,.11)
line(a,b,u,v,c,2.6+i%3,.68)
if i%3~=0 then line(a+3,b-4,a+(u-a)*.68+4,b+(v-b)*.68-3,c,1,.36)end
end
return p
end
local edges={}
local function trace(image,line,id,x,y,w,h,ui,ox,oy,scale)
local draw=ui and ui.draw_line
if not draw then ox,oy,scale=0,0,1 end
local c=tints[id]
local p=edges[x]
if not p or p.ox~=ox or p.oy~=oy or p.scale~=scale then
p=outline(x,y,w,h,c,ox,oy,scale)
edges[x]=p
end
strokes(p,line,draw)
image("swipe",x-10,y-10,w*.63,18,.38,c)
image("swipe",x+w*.48,y+h-10,w*.56,17,.41,c)
image("burst",x-62,y-39,151,99,.74,c)
image("burst",x+w-92,y+h-58,143,108,.58,c)
line(x+4,y+h,x+4,y+h+25,c,2,.46)
line(x+w-23,y+h-2,x+w-24,y+h+11,c,3,.58)
end
function Yard.ink(v,id,line,image,ui,left,top,scale)
if id==7 then drizzle(v.wallTime or 0,0,0,1440,860,line,image,ui,left,top,scale)end
if id==3 and v.teamWall then
local roster=v.teamWall.t
if not roster or not roster.name then image("tag1",68,3,170,81,1)end
if roster and roster.rosterVisible and not roster.name then trace(image,line,id,316,114,804,438,ui,left,top,scale)end
end
if id==4 and v.explore then trace(image,line,id,446,39,622,793,ui,left,top,scale)end
if v.people and(id==5 or v.linkedHeadline)then
trace(image,line,5,17,124,431,717,ui,left,top,scale)
if v.people[v.selected]then
trace(image,line,5,473,124,415,717,ui,left,top,scale)
trace(image,line,5,912,124,510,717,ui,left,top,scale)
end
end
end
local function arrowShape(s,j,y,rise,c,ox,oy,scale)
local p,stroke=pen(ox,oy,scale,9)
local tip=y+rise
stroke(s*463,y+14,s*611,tip-7,c,29,.27)
stroke(s*476,y+12,s*551,y+rise*.4,false,10,false)
stroke(s*544,y+rise*.4,s*628,tip,false,15,false)
stroke(s*503,y+23,s*589,y+rise*.65,c,4,.8)
for i=-1,1,2 do
local u=569+i*j*35
local d=tip-rise*.34-i*44
stroke(s*u,d,s*629,tip,false,13,false)
stroke(s*(u-15),d+5,s*(u+25),d+(tip-d)*.54,c,5,.88)
end
stroke(s*614,tip+4,s*643,tip+rise*.11,c,5,.62)
return p
end
local arrows={}
function Yard.canvas(ui,v,angle,draw,regions,hub,tabs,order,rect,dot,line,label,face,image,control,k,sw,sh)
if not sw then sw,sh=ui.viewport_size()end
local cam=v.canvas
local w,h=sw/k,sh/k
local l,t=800-w/2,450-h/2
local focus=cam.focus
local clip=ui.push_clip_rect and ui.pop_clip_rect
local id=if cam.active then focus else nil
local tint=Yard.color(id)
local bw=math.max(w,h*16/9)
local bh=bw*9/16
if not image("brick",800-bw/2,450-bh/2,bw,bh,1)then
rect(l,t,w,h,black)
image("yard",l,t,w,h,.39)
end
if id then
local child=cam.views[id]
if not child then return end
local side=if id==3 or id==5 or id==1 then -1 else 1
local gutter=if side<0 then l else l+w
image("tape",gutter-(if side<0 then 240 else 290),-128,548,420,.53,tint)
image("burst",1600-gutter-277,673,574,356,.41,tint)
if id==3 then image("gang",l-48,430,326,342,.16)
elseif id==5 then image("people",l+w-293,-16,274,289,.26)end
rect(l,t,w,h,black,0,.22)
child.wallTime=v.wallTime
child.hit=function(name,u,d,width,height)
if v.hit then v.hit(name,80+u,d,width,height,id)end
end
if clip then ui.push_clip_rect(sw/2-720*k,sh/2-450*k,1440*k,900*k)end
draw(ui,child,angle,{x=0,y=0,z=1,id=id,active=true,title=1})
if clip then ui.pop_clip_rect()end
local c=if cam.back then cream else tint
image("burst",-33,394,138,122,if cam.back then .96 else .46,tint)
line(59,448,14,453,c,7)
line(12,453,38,430,c,6)
line(10,452,39,471,c,7)
line(18,460,49,477,c,2)
return
end
image("tape",l-350,-244,860,752,.49,tints[1])
image("burst",l+w-296,508,577,515,.75,tints[7])
local z=cam.z
local function X(x)return 800+x*z end
local function Y(y)return 450+y*z end
local function visible(x,y,rx,ry)
return X(x+rx)>l and X(x-rx)<l+w and Y(y+ry)>t and Y(y-ry)<450+h/2
end
local function paint(name,x,y,u,d,a,c)
if visible(x,y,u*.5,d*.5)then image(name,X(x-u*.5),Y(y-d*.5),u*z,d*z,a,c)end
end
paint("king",0,-7,437,437,1)
paint("shrimp",101,223,98,83,.96)
local event=v.conflict
if v.alert then label(v.alert,X(-416),Y(320),832*z,tints[1],face(35*z,3),.5)
elseif event then
label(event.attacker.."   /   "..(event.time or "Live"),X(-420),Y(296),840*z,tints[1],face(32*z,3),.5)
label(event.place,X(-420),Y(340),840*z,cream,face(31*z,3),.5)
end
label("Perpetuity",X(-425),Y(-386),850*z,cream,face(85*z,3),.5)
if v.switchKey then
local over=cam.pointer.hover=="layout"
local tone=if over then cream else tints[4]
label("Experimental",570,144,192,cream,face(25,true),1)
line(784,145,774,170,cream,3,.8)
label(v.switchKey.."   Use Classic",796,144,232,tone,face(24,true))
line(796,176,if over then 1016 else 979,173,tone,if over then 4 else 2,.94)
if v.switchError then label(v.switchError,430,829,740,tints[4],face(24,true),.5)end
end
local native=ui.draw_line
local ox,oy,scale=sw/2,sh/2,k*z
if not native then ox,oy,scale=800,450,z end
for _,id in ipairs(order)do
local r=regions[id]
if not r then continue end
local side=if r.x<0 then -1 else 1
local tag=hub[id]
local cx,cy=X(tag.x),Y(tag.y)
local span=262*z
local c=Yard.color(id)
local sign=math.sign(r.y)
local y=sign*236
local rise=if sign==0 then -12*side else sign*137
local a=if focus==id then .95 else .74
paint("burst",side*567,y+rise*.57,254,186,a,c)
local p=arrows[id]
if not p or p.ox~=ox or p.oy~=oy or p.scale~=scale then
p=arrowShape(side,sign,y,rise,c,ox,oy,scale)
arrows[id]=p
end
strokes(p,line,native,if focus==id then cream else c,a)
if focus==id then image("news-mark",cx-span*.61,cy-span*.3,span*1.22,span*.6,.8,c)end
mark(image,label,face,id,tabs[id],cx,cy,span,c,1)
end
end
local undertone={[1]={.245,.047,.02},[3]={.229,.012,.11},[4]={.185,.122,.008},
[5]={.088,.135,.01},[6]={.185,.14,.1},[7]={0,.068,.047}}
function Yard.section(v,tabs,rect,dot,line,label,face,image,left,top,W,H)
local id=if v.team or v.naming then 3 elseif v.people or v.inspect then 5 elseif v.legend then 4 else v.tab
local c=Yard.color(id)
local t=v.wallTime or 0
rect(left,top,W,H,black)
local shade=undertone[id]or black
image("yard",left,top,W,H,1)
rect(left,top,W,H,shade,0,if id==7 then .54 else .135)
if v.explore or v.teamWall or v.news or v.inbox or v.people or v.settings then
rect(left,top,W,H,black,0,.31)
if id==7 then drizzle(t,left,top,W,H,line,image)end
image("shrimp",left+W-64,top+H-54,54,46,.91)
return
end
if id~=7 then
image("tape",left-W*.115,top-H*.24,W*.60,H*.68,if id==6 then .36 else .79,c)
image("tape",left+W*.76,top+H*.55,W*.45,H*.69,if id==6 then .24 else .65,c)
end
image("shrimp",left+W-84,top+H-74,67,47,.87,c)
if id==7 then
drizzle(t,left,top,W,H,line,image)
elseif id==1 or id==3 or(id==5 and v.linkedHeadline)then
local asset=if id==1 then "john" elseif id==3 then "gang" else "people"
local w=if id==1 then 452 else math.clamp(-left+45,273,636)
local x=if id==1 then -40 else math.max(left+1,23-w)
local y=if id==1 then 158+math.sin(t*1.8)*3 else math.min(787-w,if id==3 then 276 else 250)
image("burst",x-w*.16,y-w*.11,w*1.3,w*1.35,.74,c)
image(asset,x,y,w,w*(if id==1 then 1.25 else 1.05),.978)
if id==1 then image("burst",x+255,y+176,175,163,.32+.24*math.sin(t*2.65),c)end
end
local detail=check(v)
if id==1 then
mark(image,label,face,1,tabs[1],145,35,353,c)
label("John Dog",345,8,403,c,face(44,3))
elseif id==5 and not v.linkedHeadline then
mark(image,label,face,5,tabs[5],142,30,345,c)
elseif id==3 or id==5 then
local w=math.clamp(-left+19,219,391)
mark(image,label,face,id,tabs[id],math.max(left+w*.5+10,24-w*.5),68,w,c)
if detail then label(detail,55,-1,909,c,face(44,3))end
else
mark(image,label,face,id,tabs[id],145,28,if id==4 then 248 else 343,c)
if detail and not v.news then label(detail,337,2,732,c,face(44,3))end
end
end
local heading={[1]={-1,-1},[3]={-1,0},[4]={-1,1},[5]={1,-1},[6]={1,0},[7]={1,1}}
function Yard.place(v)
if v.tabs then return 0,0,0,0 end
local id=v.tab
if id==1 then
if v.pane=="text" then return 12,2,0,-1 end
elseif id==3 then
if v.naming then return 31,3,-1,0 end
local team=v.team
if team then
if team.cash and(team.cash.picking or team.cash.review)then
if team.cash.confirm then return 32,4,-1,0 end
return 33,3,-1,0
end
if team.posting or team.manage then return 34,3,-1,0 end
return 3,1,-1,0
end
elseif id==4 then
if v.legend then return 47,2,0,1 end
if v.explore then return 41,2,1,0 end
if v.atlas and v.atlas.selectedSite then return 42,2,-1,0 end
if v.tree then return 43,2,0,1 end
if v.timeline then return 44,5,0,1 end
if v.raidOrder or v.team then return 45,5,-1,0 end
if v.siteAction then return 46,4,-1,0 end
if v.ops then return 47,3,0,1 end
elseif id==5 then
if v.inspect then return 51,3,1,0 end
if v.record then return 52,2,1,-1 end
if v.find then return 5,1,1,-1 end
elseif id==6 then
if v.inspect then return 61,3,1,0 end
if v.linkedHeadline then return 62,2,1,0 end
elseif id==7 then
if v.featureGroups then return 71,2,0,1 end
end
local way=heading[id]or heading[1]
return id,1,way[1],way[2]
end
function Yard.travel(a,b)
local old,depth,bx,by=Yard.place(a)
local new,level,dx,dy=Yard.place(b)
if old==new then return 0,0 end
if old==0 or new==0 then
local way=heading[if old==0 then b.tab else a.tab]or heading[1]
local sign=if old==0 then 1 else -1
return way[1]*sign,way[2]*sign
end
if old>=301 and new>=301 then return if(new-old)%6==1 then 1 else -1,0 end
if depth>level then return -bx,-by end
return dx,dy
end

local function tile(ui,v,angle,draw,x,y,w,h)
local l,r=math.max(0,x),math.min(w,x+w)
local a,b=math.max(0,y),math.min(h,y+h)
if r<=l or b<=a then return end
ui.push_clip_rect(l,a,r-l,b-a)
local shift={
viewport_size=ui.viewport_size,load_font=ui.load_font,measure_text=ui.measure_text,
draw_rect=function(u,z,...)ui.draw_rect(u+x,z+y,...)end,
draw_line=function(u,z,s,t,...)ui.draw_line(u+x,z+y,s+x,t+y,...)end,
draw_text=function(u,z,...)ui.draw_text(u+x,z+y,...)end,
}
if ui.draw_image then
shift.draw_image=function(name,u,z,...)return ui.draw_image(name,u+x,z+y,...)end
end
draw(shift,v,angle)
ui.pop_clip_rect()
end
local overview,region,camera
local function zoom(ui,v,angle,draw)
local w,h=ui.viewport_size()
local t=v.wallTime or 0
if v.tabs then overview=v else region=v end
local target=if v.tabs then 0 else 1
if not camera or t<camera.t then camera={level=target,t=t}end
local step=math.clamp((t-camera.t)/.27,0,1)
camera.t=t
camera.level+=math.clamp(target-camera.level,-step,step)
if not overview or not region or camera.level==target then
v.inTransit=nil
return draw(ui,v,angle)
end
local k=math.min(w/1600,h/900)
local a=places[region.tab]or places[1]
local q=camera.level
q=q*q*(3-2*q)
local function layer(view,z,mix,x,y)
local function X(u)return(u-w/2)*z+w/2+x end
local function Y(u)return(u-h/2)*z+h/2+y end
local proxy={
viewport_size=ui.viewport_size,load_font=ui.load_font,measure_text=ui.measure_text,
draw_line=function(u,b,s,d,r,g,c,o,m)ui.draw_line(X(u),Y(b),X(s),Y(d),r,g,c,o*mix,m*z)end,
draw_rect=function(u,b,s,d,r,g,c,o,m)ui.draw_rect(X(u),Y(b),s*z,d*z,r,g,c,o*mix,(m or 0)*z)end,
draw_text=function(u,b,str,r,g,c,o,...)ui.draw_text(X(u),Y(b),str,r,g,c,o*mix,...)end,
}
if ui.draw_image then proxy.draw_image=function(name,u,b,s,d,r,g,c,o)
return ui.draw_image(name,X(u),Y(b),s*z,d*z,r,g,c,o*mix)
end end
if ui.push_clip_rect then
proxy.push_clip_rect=function(u,b,s,d)ui.push_clip_rect(X(u),Y(b),s*z,d*z)end
proxy.pop_clip_rect=ui.pop_clip_rect
end
local copy=table.clone(view)
copy.inTransit=true
if view~=v then copy.hit=function()end end
draw(proxy,copy,angle)
end
local dx,dy=(a[1]-800)*k,(a[2]-450)*k
local z=1+2.4*q
layer(overview,z,1,-dx*q*z,-dy*q*z)
layer(region,z/3.4,q,dx*(1-q),dy*(1-q))
end
local last,slide
function Yard.transition(ui,v,angle,draw)
if v.pointer and v.open and v.wall and not v.talk then
if not ui.push_clip_rect or not ui.pop_clip_rect then return draw(ui,v,angle)end
return zoom(ui,v,angle,draw)
end
camera=nil overview=nil region=nil
if not v.open or not v.wall or v.talk or v.live and v.live.show or not ui.push_clip_rect or not ui.pop_clip_rect then
last=nil slide=nil
return draw(ui,v,angle)
end
local t=v.wallTime or 0
if last and t>=(last.wallTime or 0)then
local x,y=Yard.travel(last,v)
if x~=0 or y~=0 then
local duration=if last.tabs or v.tabs then .25 else .19
local start=t
if slide and Yard.place(slide.from)==Yard.place(v)then
start=t-duration*math.clamp(1-(t-slide.start)/slide.duration,0,1)
end
slide={from=last,x=x,y=y,start=start,duration=duration}
end
else slide=nil end
last=v
if not slide or t-slide.start>=slide.duration then slide=nil return draw(ui,v,angle)end
local w,h=ui.viewport_size()
local p=math.clamp((t-slide.start)/slide.duration,0,1)
p=p*p*(3-2*p)
local dx,dy=slide.x*w,slide.y*h
local x,y=math.round(-p*dx),math.round(-p*dy)
if dx~=0 and dy~=0 then
ui.draw_rect(0,0,w,h,.045,.065,.075,1,0)
if ui.draw_image then
ui.draw_image("InPerpetuityWalls/yard.png",x+dx,y,w,h,.83,.83,.83,1)
ui.draw_image("InPerpetuityWalls/yard.png",x,y+dy,w,h,.83,.83,.83,1)
end
end
tile(ui,slide.from,angle,draw,x,y,w,h)
tile(ui,v,angle,draw,x+dx,y+dy,w,h)
end
function Yard.live(a,sw,sh,k,l,t,line,label,face)
local cx=((a.x+a.w*.5)*sw-l)/k
local y=(a.y*sh-t)/k
local below=y<102
local tip=if below then y+a.h*sh/k else y
local dy=if below then 1 else -1
local tx=math.clamp(cx,245,1195)
local ty=if below then tip+22 else tip-94
for _,side in ipairs({-1,1})do
local x=cx+side*11
line(cx,tip,x,tip+dy*14,black,8)
line(cx,tip,x,tip+dy*14,tints[5],4)
end
label(a.name,tx-242,ty,484,cream,face(32,3),.5,true)
label(tostring(math.floor(a.distance+.5)).." m",tx-126,ty+43,252,tints[5],face(22,true),.5,true)
end
return Yard
end)()

local SiteView=(function()
local M={}
local unit=.01925
function M.project(s)
return 152+(s.x+2722)*unit,190+(1084-s.y)*unit
end
M.unit=unit
local shore,landColor={.52,.64,.61},{.19,.27,.255}
local coastline={
{119,29,124,30,112,33,108,44,106,42,100,46,99,50,103,52,93,51,109,33,119,29},
{163,31,172,36,167,38,165,33,158,35,155,41,162,44,162,48,157,50,150,47,151,40,146,40,148,33,163,31},
{170,42,179,52,177,58,170,58,165,54,170,42},
{129,46,144,50,142,53,144,56,157,54,163,58,168,56,169,61,186,64,190,75,186,80,195,85,196,92,205,96,205,123,214,141,214,146,211,146,213,148,210,148,213,150,208,150,211,153,203,163,205,172,216,172,224,166,229,169,230,176,234,175,230,167,225,166,227,164,237,171,235,174,238,176,239,173,227,161,233,154,241,166,246,169,248,189,246,209,248,229,233,217,232,208,221,212,208,208,205,201,202,201,199,211,205,208,200,219,205,220,207,215,219,219,220,215,223,214,233,222,234,225,220,226,224,238,227,234,229,242,217,253,206,250,204,258,193,270,195,261,203,255,199,256,192,243,203,238,208,239,208,246,205,246,207,250,221,243,220,239,211,241,209,238,210,232,220,231,219,227,201,220,195,223,197,226,188,243,189,250,181,255,186,264,183,265,180,258,177,260,180,255,176,260,182,268,173,273,179,274,179,282,175,279,177,287,169,284,172,276,161,283,165,270,161,266,164,270,163,279,158,281,157,294,161,293,158,297,163,308,170,310,168,318,152,336,139,343,136,341,147,333,162,313,163,308,159,306,157,297,154,300,156,303,150,304,145,312,147,306,156,295,155,284,152,300,145,307,140,302,145,299,143,294,141,300,141,294,139,299,135,297,140,292,138,287,141,294,142,289,147,288,141,287,142,283,139,286,140,281,141,283,139,271,139,278,135,280,139,281,138,286,133,284,134,281,132,284,129,281,128,287,129,281,126,282,129,280,127,278,129,276,128,271,139,270,141,265,135,269,134,264,121,265,123,263,119,261,120,265,118,263,117,266,103,262,99,255,100,249,103,251,105,248,100,249,102,247,92,245,93,241,87,238,80,220,67,214,60,203,64,202,61,200,62,195,64,200,77,197,85,204,87,202,83,197,66,191,62,175,54,174,78,151,78,148,73,146,77,145,77,142,68,145,68,149,61,156,54,149,57,142,68,139,76,129,73,116,59,123,49,119,38,122,41,115,48,115,59,106,83,107,88,100,91,83,103,72,111,71,111,64,114,67,119,65,116,57,120,55,118,52,122,53,121,49,129,46},
{184,49,184,60,179,58,180,55,183,57,182,53,184,49},
{94,54,97,65,89,69,92,60,86,61,86,58,94,54},
{100,55,105,54,109,66,99,66,98,55,100,55},
{172,69,165,73,169,73,174,79,176,75,171,73,172,69},
{77,77,79,91,84,93,77,102,65,101,64,98,75,86,77,77},
{215,85,220,90,210,109,208,102,212,102,215,85},
{171,104,159,112,154,108,155,117,151,118,155,118,155,128,163,134,178,122,177,110,171,104},
{81,108,74,109,73,114,77,129,84,117,93,117,95,121,94,116,82,114,81,108},
{206,111,213,111,214,124,224,145,220,148,209,129,206,111},
{46,124,53,126,54,131,50,133,46,130,46,124},
{26,143,28,151,24,154,26,143},
{223,148,227,149,226,156,222,151,223,148},
{216,152,222,152,227,160,220,154,211,153,216,152},
{214,155,220,156,224,161,215,169,207,165,209,159,214,155},
{22,156,26,171,23,170,19,159,22,156},
{124,158,116,164,121,164,119,177,122,161,126,159,124,158},
{167,162,162,163,162,169,168,169,167,162},
{133,170,131,174,121,179,124,184,119,181,121,183,118,189,121,190,114,192,125,193,124,190,126,193,135,193,129,193,130,189,134,189,141,195,141,177,140,175,140,181,138,178,135,183,137,172,133,170},
{189,172,175,185,159,192,181,184,182,180,189,172},
{205,173,198,183,202,197,200,200,211,199,215,208,231,208,226,191,229,183,233,182,231,182,231,177,226,179,222,173,205,173},
{213,182,216,183,216,191,214,190,213,182},
{36,190,39,190,35,196,36,206,41,204,40,216,44,220,46,217,42,215,49,219,51,214,53,220,49,224,42,224,37,218,33,202,36,190},
{142,195,140,201,133,202,147,204,149,202,141,199,142,195},
{220,197,224,201,217,206,214,201,220,197},
{119,198,111,204,119,201,133,202,119,198},
{88,202,86,204,90,208,108,210,151,240,133,225,108,210,111,205,108,208,100,208,97,204,91,207,88,202},
{176,202,175,208,183,223,176,202},
{131,214,127,215,127,220,131,222,131,214},
{92,214,90,218,96,221,103,219,112,222,104,214,92,214},
{64,220,66,224,71,226,68,221,81,228,80,239,88,253,86,258,95,267,88,257,93,254,102,273,79,260,79,257,83,258,79,255,82,253,81,250,76,246,76,234,72,231,73,229,61,225,64,220},
{199,226,207,230,196,237,199,226},
{238,228,250,237,245,237,243,245,234,244,232,236,236,233,231,235,229,232,231,229,238,228},
{142,251,139,255,144,257,140,264,145,259,153,263,141,254,150,251,142,251},
{108,265,115,269,115,266,120,266,121,270,112,272,108,265},
{126,265,130,265,133,269,129,267,124,274,121,266,126,265},
{103,266,114,275,113,281,116,272,123,273,122,279,122,276,118,278,121,280,118,285,118,281,110,285,110,278,108,280,105,274,106,278,103,278,104,271,101,268,103,266},
{190,266,193,267,185,273,186,280,183,275,183,283,177,289,181,281,180,270,190,266},
{161,284,162,288,177,289,160,290,161,284},
{132,285,134,285,134,293,137,288,133,295,129,294,130,287,134,287,132,285},
{187,285,185,294,176,308,171,310,170,303,177,300,177,296,187,285},
{132,297,134,298,128,301,134,301,133,304,138,307,143,306,143,313,129,310,128,306,133,304,128,305,127,300,132,297},
{70,320,78,323,84,334,82,340,79,338,79,345,79,341,84,340,115,349,120,348,116,341,122,340,121,347,127,348,128,352,102,354,99,350,106,349,91,343,67,351,56,349,54,347,59,342,61,331,70,320},
{55,326,57,336,53,343,47,342,55,326}
}
local landBands={}
do
local cuts={}
for y=1.5,380,3 do
table.clear(cuts)
for _,p in ipairs(coastline)do
for k=3,#p,2 do
local lo,hi=p[k-1],p[k+1]
if(lo<=y)~=(hi<=y)then
table.insert(cuts,p[k-2]+(p[k]-p[k-2])*(y-lo)/(hi-lo))
end
end
end
table.sort(cuts)
for j=2,#cuts,2 do
table.insert(landBands,{cuts[j-1],y-1.5,cuts[j]-cuts[j-1]})
end
end
end
M.coastline,M.bands,M.shore,M.land=coastline,landBands,shore,landColor

function M.locator(rect,line,label,face,muted,x,y,w,h,z,image)
local ox,oy=x+w*.5-152*z,y+h*.5-190*z
if not image or not image("terrain",ox,oy,304*z,380*z,1)then
for _,b in ipairs(landBands)do rect(ox+z*b[1],oy+z*b[2],z*b[3],3*z+.46,{.48,.355,.13},0,.56)end
for _,p in ipairs(coastline)do
for j=3,#p,2 do line(ox+z*p[j-2],oy+z*p[j-1],ox+z*p[j],oy+z*p[j+1],{1,.802,.37},1.5*z)end
end
end
local u,t=x+w-32,y+46
label("N",u-21,t-26,42,muted,face(18,true),.5)
line(u,t,u,t+20,muted,2)
line(u-6,t+9,u,t,muted,2)
line(u+6,t+9,u,t,muted,2)
u,t=x+w-22,y+h-25
label("2 km",u-1000*unit*z-31,t-27,62,muted,face(18),.5)
line(u-2000*unit*z,t,u,t,muted,2)
line(u-2000*unit*z,t-5,u-2000*unit*z,t+1,muted,2)
line(u,t-5,u,t+1,muted,2)
return function(s)
local a,b=M.project(s)
return ox+z*a,oy+z*b
end
end

function M.operation(w,C,S,map,rt,i,dist,timeLeft)
local p,b=C.sites[i],w.bases[i]
local kind=map.kind(w,i,rt.pin)
local status=if kind=="War" then "Turf war" elseif kind=="Planned" then "Raid tip" elseif kind=="Intel" then "Officer located" elseif kind=="Operation" then "" else kind
if S.away and S.away(w,i)then status="Leader in convoy" end
return{id=i,owned=b.owner==C.player,site=p.label,store=p.storefront,owner=b.owner,
label=if b.vacantUntil then "Secured" else C.groups[b.owner].label,kind=kind,timing=map.timing(w,i,kind),
leader=if kind=="Objectives" then "Finish GTA objectives ("..(b.tasks or w.claim.tasks)..") before the 24h handoff."
elseif b.vacantUntil then timeLeft(b.vacantUntil)elseif b.head.due then "Vacant   /   "..timeLeft(b.head.due)
elseif S.located(w,i)then S.rank(w,i).."   /   "..S.displayName(b.head)else "Officer unidentified",
rate=if b.owner==C.player then S.crew.rate(w,i)else p.rate,distance=dist(i),status=if w.hq==i and status=="" then "Home" else status}
end

local cached
function M.pins(C,land)
if cached and cached.world==C and#land==#cached.land then
local same=true
for k,i in ipairs(land)do
if i~=cached.land[k]then same=false break end
end
if same then return cached.pins end
end
local pins={}
for _,i in ipairs(land)do
local site=C.sites[i]
table.insert(pins,{id=i,x=site.x,y=site.y,dx=0,dy=0})
end
local spacing=if#pins>8 then 14 else 21
for pass=1,16 do
local moved=false
for k,p in ipairs(pins)do
for j=1,k-1 do
local q=pins[j]
local x=(p.x-q.x)*unit+p.dx-q.dx
local y=(q.y-p.y)*unit+p.dy-q.dy
local d=x*x+y*y
if d>=spacing*spacing then continue end
if d==0 then x=1 d=1 end
d=math.sqrt(d)
local push=(spacing+.1-d)*.5/d
p.dx+=x*push p.dy+=y*push
q.dx-=x*push q.dy-=y*push
moved=true
end
end
if not moved then break end
end
table.sort(pins,function(p,q)
local a,b=p.y*unit-p.dy,q.y*unit-q.dy
return if a==b then p.x<q.x else a>b
end)
cached={world=C,land=land,pins=pins}
return pins
end
local function findPin(pins,id)
for k,p in ipairs(pins)do if p.id==id then return k end end
end
function M.familyInput(ui,w,S,C,rt,dx,dy,enter,action,leave,visible)
if dx==0 and dy==0 and not enter then return end
ui.routeWarning=nil
if dx<0 then
if ui.treeFocus then ui.treeFocus=false else leave()end
return
end
local id=S.teams[ui.fam]
local land=visible or S.command(w,id)
if#land==0 then return end
if dx>0 then
ui.treeFocus=true
elseif ui.treeFocus then
if enter then action(true)
else ui.branch=land[math.clamp((table.find(land,ui.branch)or 1)+dy,1,#land)]end
else
local pins=M.pins(C,land)
local k=findPin(pins,ui.familySite)
if not k then return end -- never route a confirmation to a different site
if enter then rt.gpsSite={id=ui.familySite,owner=id}
else ui.familySite=pins[(k-1+dy)%#pins+1].id end
end
end
function M.familySites(v,ui,w,S,C,rt,map,land,dist,timeLeft)
local pins=M.pins(C,land)
local k=findPin(pins,ui.familySite)
if not k then
ui.routeWarning=nil
ui.familySite=pins[1]and pins[1].id
k=1
end
v.tree.pins=pins
if not ui.familySite then return end
local info=M.operation(w,C,S,map,rt,ui.familySite,dist,timeLeft)
v.tree.operation=info
if not ui.treeFocus and ui.lastFamilySite~=info.id and S.located(w,info.id)then
ui.branch=info.id
v.tree.selected=table.find(land,ui.branch)
v.tree.pinned=rt.pin==ui.branch
end
ui.lastFamilySite=info.id
info.index=k
local original=C.sites[info.id].owner
if original~=info.owner then info.origin="Originally held by "..C.groups[original].label end
info.warning=ui.routeWarning
if not ui.treeFocus then
v.nav="Site "..k.." / "..#pins
v.primary="Set GPS"
end
end
function M.requestedSite(request,ui,w,S,operations)
if not request or not ui.open or ui.tab~=4 or ui.tabs then return end
if type(request)=="number" then
if not S.mapVisible(w,request)then return end
local cam=ui.explore
if cam and(cam.selected~=request
or w.bases[request].owner~=cam.owner)then return end
if not ui.fam and operations[ui.ops]==request then return request end
elseif ui.fam and not ui.treeFocus and S.teams[ui.fam]==request.owner and ui.familySite==request.id then
if S.mapVisible(w,request.id)and w.bases[request.id].owner==request.owner then return request.id end
end
end

function M.raidCounts(war,s,actors)
local attackers,defenders=0,0
for _,p in ipairs(actors)do
if p.down or p.unknown or p.prone or p.killed then continue end
if p.role=="raider" then
if p.owner==war.attacker then attackers+=1 end
elseif p.owner==s.owner then defenders+=1 end
end
return attackers,defenders
end

function M.pace(cfg,w,r)
if r then
cfg.warGap=({2400,1200,600})[r.raids]or 1200
local k=({2,1,.25})[r.street]or 1
cfg.eventGap,cfg.eventJitter,cfg.clashGap=200*k,70*k,360*k
cfg.timer=r.timer==true
cfg.turf=r.turf==true
end
if not w then return end
w.warAt=math.min(w.warAt,w.t+cfg.warGap*1.1)
w.encounterAt=math.min(w.encounterAt,w.t+(cfg.eventGap+cfg.eventJitter)*(cfg.streetIntervalScale or 1))
if type(w.nextClash)=="number" then w.nextClash=math.min(w.nextClash,w.t+cfg.clashGap)end
end
function M.turf(w,C,x,y,owner,far)
local best,found,label=if far then math.huge else 500^2,nil,nil
for i,p in ipairs(C.sites)do
local b=w.bases[i]
if not b or p.retired or b.vacantUntil or b.owner==C.player or b.owner=="Vacant" or(owner and b.owner~=owner)then continue end
local d=(p.x-x)^2+(p.y-y)^2
if d<=best then best,found,label=d,b.owner,p.label end
end
return found,label,found and math.sqrt(best)
end
function M.ground(w,C,x,y,owner)
local who,label,d=M.turf(w,C,x,y,owner,true)
return if who then string.format("%s / %s / %.0f m",who,label,d)else "no site"
end
function M.timer(w,cfg,S,C,clock)
local a=w.war or w.plan
if a then
local crew=w.bases[a.site].owner==C.player
local left=if not w.war then S.raidWait(w,true)elseif w.t>=a.ends then "Live" else clock(a.ends-w.t)
return(if crew then "Raid on your crew" else "Gang war").."   /   "..C.sites[a.site].label..(if left=="" then "" else "   /   "..left)
end
if cfg.wars and S.enabled(w,"wars")then return "Next gang war   /   "..clock(w.warAt-w.t)end
return nil
end
local fullCard
function M.card(w,rt,C,S,cfg,d,timeLeft)
local info=fullCard(w,rt,C,S,cfg,d,timeLeft)
local s=rt.scene
if not info or not cfg.fade or info.attackers or(w.claim and w.claim.site==s.i)then return info end
local key=tostring(info.action)..tostring(info.status)..tostring(info.remaining)
if s.cardKey~=key then s.cardKey=key s.cardTill=w.t+8 end
return if w.t<s.cardTill then info else nil
end
function fullCard(w,rt,C,S,cfg,d,timeLeft)
local s=rt.scene
local i=s.i
local b=w.bases[i]
local claim=w.claim and w.claim.site==i and w.claim
local war=w.war and w.war.site==i and s.battle==w.war.attacker and w.war
if b.vacantUntil and s.handoff and timeLeft and d<=cfg.radius then
return{title=s.center.label,id=C.player,owner=C.groups[C.player].label,action="Secured",
status="Crew arrival",timing=timeLeft(b.vacantUntil)}
end
if b.owner~=s.owner or b.vacantUntil or b.owner=="Vacant" or s.handoff then return end
if s.owner==C.player and not war then return end
local range=if claim then cfg.exitRange elseif war then cfg.spawnRange else cfg.radius
if d>range+(if s.hudInside and not claim then 18 else 0)then s.hudInside=nil return end
s.hudInside=true
local info={title=s.center.label,id=s.owner,owner=C.groups[s.owner].label}
if claim then
local odds,n,total=S.odds(claim,w)
s.closed=true
info.remaining=total-n+(if s.others then s.others()else 0)
info.action=if claim.tasks and not claim.vacant then "Objectives "..claim.tasks else "Takeover "..odds.."%"
info.status=if claim.tasks then "Finish objectives" else "Exit in "..math.max(1,math.ceil(cfg.exitRange-d)).." m"
info.hint=if claim.vacant and odds<100 then "No leader. Lower takeover chance."
elseif claim.tasks then "Complete GTA objectives before handoff"
elseif info.remaining>0 and odds<100 then s.where or "Clear defenders to improve your odds"
else "Leave the area to start the 24h handoff"
if s.unconfirmed and s.unconfirmed==info.remaining then info.timing=s.unconfirmed.." out of sight" end
return info
elseif b.tasks then
info.action="Objectives "..b.tasks
info.status="Takeover won"
info.hint=if rt.regroupAt==i then "GTA regrouping. Revisit when it reopens"
else "Finish GTA objectives to start handoff"
info.pending=true
return info
end

local standing,guards,leader=0,{},nil
for _,p in ipairs(rt.actors)do
if p.owner~=s.owner or p.role=="raider" then continue end
local uid=if p.role=="head" then s.uid elseif p.identity then p.identity.uid else nil
if not uid or guards[uid]then continue end
if p.role=="head" then leader=if p.killed then "down" elseif p.down or p.unknown then nil elseif p.prone then "wounded" else "active" end
if p.down or p.unknown or p.killed or(p.prone and p.role~="head" and cfg.countIncapacitated)then continue end
guards[uid]=true
standing+=1
end
standing+=if s.others then s.others()else 0
if war and war.leaderDown then leader="down" end
if leader or standing>0 or b.head.due then info.remaining=standing end
info.status=if leader=="down" then "Leader down" elseif b.head.due then "Leader post vacant"
elseif leader=="wounded" then "Leader wounded" elseif leader then "Leader active" else "No leader in sight"
if war then
info.offense=war.attacker==C.player
info.home=s.owner==C.player
info.action=if info.offense then "You attack" elseif info.home then "You defend" else "Turf war"
if info.home then
info.id=war.attacker
info.owner=C.groups[war.attacker].label
end
info.attackers,info.remaining=M.raidCounts(war,s,rt.actors)
info.hint=if s.entryBlocked then "Approach blocked. Retrying deployment"
elseif info.home and info.attackers>0 then "Repel the attackers"
elseif not info.home and s.where and(info.remaining>0 or s.unseen)then s.where
elseif s.resting and s.resting>0 and not cfg.countIncapacitated then s.resting.." wounded / still defending"
elseif s.pendingPost then "Defender deploying"
elseif info.offense and info.remaining>0 then "Clear the defenders"
elseif s.unseen then "Defenders out of sight"
elseif not war.wave then "Checking both sides"
elseif info.offense and s.wave and s.wave:pending_count()>0 then "Your crew is deploying"
elseif info.home then "Hold the site"
else nil
elseif S.away and S.away(w,i)then
info.status="Leader in convoy"
info.hint="Check back after the convoy arrives"
elseif b.head.due and timeLeft then
info.hint="New leader in "..timeLeft(b.head.due)
if S.vacantPost and S.vacantPost(w,i)and S.enabled(w,"claims")and standing>0 then
info.action="Clear defenders"
if s.alert and s.where then info.timing="Leader in "..timeLeft(b.head.due)info.hint=s.where end
end
elseif S.enabled and not S.enabled(w,"claims")then info.hint="Site takeovers disabled"
elseif not leader then
local e=w.event
local a=rt.officer
if e and e.field and e.person==b.head.uid and a and a.uid==e.person and a.i==i and a.wx and a.wy
and(a.wx-s.center.x)^2+(a.wy-s.center.y)^2>cfg.radius^2 then
info.status="Leader off site"
info.hint="Return after the encounter"
elseif s.leadLoading then
info.status="Leader loading"
info.hint="Wait for the leader to arrive"
elseif rt.failed or s.loadFailed or s.noSpace then
info.status=if rt.failed then "Lost contact" elseif s.noSpace then "No clear post" else "Load failed"
info.hint="Leave the area and return to retry"
elseif s.since and w.t-s.since<4 then
info.status="Checking posts"
info.hint="Give residents time to arrive"
else
info.hint="No claim yet. Revisit this site later"
end
elseif leader=="wounded" then info.hint="The leader is still alive"
elseif s.alert then info.action="Alerted" info.hint=s.where
elseif S.onWatch and S.onWatch(w,i)then info.hint="Another site warned this crew" end
return info
end

function M.draw(info,face,width,rect,dot,line,label,emblems,colors,night,white,body,mint,red,gold)
local tone=colors[info.id]or body
local small=face(18)
local height=if info.attackers then 145 else 119
if info.hint then label(info.hint,17,height-6,344,gold,face(16))end
emblems.draw(info.id,28,24,11,tone,rect,dot,line)
label(info.owner,47,12,175,tone,face(20,true))
label(info.action,223,13,139,if info.action=="Alerted" then red else gold,face(18,true),1)
label(info.title,17,41,344,white,if width(info.title,face(24,true))>344 then face(20,true)else face(24,true))
if info.attackers then
local left=if info.offense then "Your crew  "..info.attackers elseif info.home then "Your crew  "..info.remaining else "Attackers  "..info.attackers
local right=if info.home then "Attackers  "..info.attackers else "Defenders  "..info.remaining
label(left,17,86,160,if info.home or info.offense then mint else white,small)
label(right,180,86,181,if info.home or info.offense then tone else white,small,1)
local status=info.status
if info.home or info.offense then
status=if status=="Leader down" then "leader down" elseif status=="Leader active" then "leader active"
elseif status=="Leader wounded" then "leader wounded" elseif status=="Leader post vacant" then "post vacant" else "leader unseen"
status=(if info.home then "Your " else "Their ")..status
end
label(status,17,114,344,body,small)
return
end
label(info.status,17,88,184,body,small)
local n=info.remaining
local count=info.timing or(if n then n..(if n==1 then " defender left" else " defenders left")elseif info.pending then "Handoff pending" else "")
label(count,199,87,162,if n==0 then mint else white,face(18,true),1)
end
return M
end)()

local PaintMap=(function()
local M={}
local cols,rows=76,95
function M.survey(f,call,geo,player,open,adaptive)
f=f or{cells={},at=0,dirty=true,lines={},changes={}}
local cells=f.cells
local x,y=geo.project(player)
local cx,cy=math.floor(x/4),math.floor(y/4)
local moved=f.cx~=cx or f.cy~=cy
local now=player.hudTime
local quiet=not open and now and f.scanned and f.active==0 and not moved
if quiet and f.checked and now>=f.checked and now-f.checked<200 then f.slept=true return f end
f.checked=if quiet then now else nil
local function sample(i,j)
if i<0 or j<0 or i>=cols or j>=rows then return end
local k=j*cols+i
local visible
if not f.unsupported then
visible=call("MAP::_IS_LOCATION_REVEALED_IN_FOW_AREA","v3,u32->b",
(4*i+2-152)/geo.unit-2722,1084-(4*j+2-190)/geo.unit,player.z or 0,0)
if type(visible)~="boolean" then f.unsupported=true end
end
if f.unsupported then visible=cells[k]or((i-cx)^2+(j-cy)^2<=2)end
if(cells[k]==true)~=visible then
cells[k]=visible f.dirty=true
if f.lines then f.changes[j]=true end
f.active=30
end
end
if moved or(open and f.slept)then
f.slept=nil
f.cx,f.cy=cx,cy
if moved then f.active=30 end
for i=cx-1,cx+1 do for j=cy-1,cy+1 do sample(i,j)end end
end
if not f.unsupported then
local idle=adaptive and open and f.scanned and f.active==0
if idle or quiet then
local n=f.near or 0
sample(cx+n%3-1,cy+math.floor(n/3)-1)
f.near=(n+1)%9
end
if(f.active or 0)>0 then f.active-=1 end
for _=1,if open and not idle then 36 elseif quiet then 4 else 5 do
local k=f.at
sample(k%cols,math.floor(k/cols))
f.at=(k+1)%(cols*rows)
if f.at==0 then f.scanned=true end
end
end
return f
end
function M.runs(f)
if not f.dirty then return f.runs end
local lines=f.lines
if not lines then lines={}f.lines=lines f.changes={}end
local changes=f.changes
if not next(changes)then
if not f.runs and not next(f.cells)then
f.runs={}f.dirty=false return f.runs
end
for j=0,rows-1 do changes[j]=true end
end
local cells=f.cells
for j in pairs(changes)do
local line=lines[j]or{}
table.clear(line)
local offset=j*cols
local i=0
while i<cols do
if not cells[offset+i]then i+=1 continue end
local start=i
repeat i+=1 until i>=cols or not cells[offset+i]
table.insert(line,start*128+i)
end
lines[j]=line
end
table.clear(changes)
local runs,prior={},{}
for j=0,rows-1 do
local line=lines[j]
if not line then continue end
local y=j*4
for _,key in ipairs(line)do
local r=prior[key]
if r and r[2]+r[4]==y then r[4]+=4 else
local start=math.floor(key/128)
r={start*4,y,(key%128-start)*4,4}
table.insert(runs,r)
prior[key]=r
end
end
end
f.runs=runs f.dirty=false
return runs
end
local ink={.045,.065,.075}
local cream={1,.95,.83}
local jade={.27,.88,.81}
local mist={.70,.79,.79}
local rose={1,.31,.46}
local lime={.83,.98,.28}
local gold={1,.775,.16}
local top=108
local scale=1.70
local function project(u,z)
return 193+scale*u,top+16+scale*z
end
function M.point(s,geo)
return project(geo.project(s))
end
local ice={.33,.94,1}
local white={1,1,1}
function M.player(x,y,t,line,dot,compact)
local r=if compact then 10 else 13
local reach=r+(if compact then 3 else 5)+1.5*math.sin((t or 0)*3.7)
for s=-1,1,2 do
for d=-1,1,2 do
line(x+s*r,y,x,y+d*r,ink,6)
end
end
for s=-1,1,2 do
for d=-1,1,2 do
line(x+s*r,y,x,y+d*r,white,2.7)
end
line(x+reach*s,y,x+(reach+3)*s,y,ice,3)
line(x,y+reach*s,x,y+(reach+3)*s,ice,3)
end
dot(x,y,4.7,ink)
dot(x,y,2.9,ice)
end
local function fallback(line,contours)
for _,coast in ipairs(contours)do
local x,y=project(coast[1],coast[2])
for n=3,#coast,2 do
local u,z=project(coast[n],coast[n+1])
line(x,y,u,z,jade,2)
x,y=u,z
end
end
end
local function transferSummary(a,v)
local n=a.transfers
local summary=if n>0 then(if a.partial then "At least " else "")..n..
(if n==1 then " takeover" else " takeovers").." across "..a.touched..
(if a.touched==1 then " site" else " sites")
elseif a.partial then "No takeovers on record" else "No sites have changed hands"
local detail
if a.peak>=2 then
detail=(if a.ties>1 then a.ties.." sites tied" else v.sites[a.hot].label)..
"   /   "..a.peak.." takeovers"..(if a.ties>1 then " each" else "")
elseif a.counts.Vacant>0 then
detail="Awaiting a new owner   /   "..a.counts.Vacant
else
detail="Site ownership at the start of the campaign and today"
end
return summary,detail
end
function M.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,badge,emblems,geo)
local a=v.atlas
if not a then return false end
if not image or not image("terrain",193,top+16,304*scale,380*scale,1)then fallback(line,geo.coastline)end
if image then image("map",0,top,1440,679,1)end
local small,bold,body=face(20),face(24,3),face(23)
local function tone(id)return if id=="Vacant" then mist else(colors and colors[id])or mist end
local marker,pen=face(44,3),face(31,3)
local function span(s,f)return if width then width(s,f)else#s*14 end
local function fitted(s,x,y,w,c,f,outline)
if span(s,f)>w then f=face(29,2)end
if span(s,f)>w then f=face(23,2)end
label(s,x,y,w,c,f)
return math.min(w,span(s,f))
end
local function crest(id,x,y,r)
if emblems and emblems.draw then emblems.draw(id,x,y,r,tone(id),rect,dot,line)
else dot(x,y,r-2,tone(id))end
end
local function pin(x,y,r,color,changed)
if changed then dot(x,y,r+4.5,cream)end
dot(x,y,r+2.6,ink)
dot(x,y,r,color)
if r>=7 then dot(x,y,2,ink)end
end
fitted(a.sites.." operations",42,top+55,273,cream,pen,true)
label("N",712,top+29,50,cream,face(22,true),.5)
line(737,top+60,737,top+90,cream,2)
line(727,top+76,737,top+59,cream,3)
line(747,top+76,737,top+59,cream,3)
label("2 km",699,top+104,76,mist,small,.5)
local half=1000*geo.unit*scale
line(737-half,top+139,737+half,top+139,mist,2)
for _,u in ipairs({737-half,737+half})do line(u,top+132,u,top+139,mist,2)end
pin(592,top+583,7,tone("Crew"),false)
pin(592,top+625,7,tone("Crew"),true)
label("Current owner",615,top+569,205,cream,body)
label("Changed hands",615,top+611,205,cream,body)
local raid=v.conflict
local focus=a.selectedSite
for i,s in ipairs(v.sites)do
if s.retired or(v.known and not v.known[i])or i==focus then continue end
local x,y=M.point(s,geo)
local owner=a.owners[i]
local hit=not a.selectedOwner or owner==a.selectedOwner
local c=tone(owner)
pin(x,y,if hit then 5.4 else 3.25,c,a.moves[i]>0)
if a.selectedOwner and hit then
line(x-4,y-13,x+4,y-13,cream,2)
end
end
if raid and v.sites[raid.site]and not v.sites[raid.site].retired then
local x,y=M.point(v.sites[raid.site],geo)
local warning=if raid.kind=="War" then rose else gold
dot(x,y,14,warning)
dot(x,y,12,ink)
if badge then badge(raid.kind,x,y,11,tone(a.owners[raid.site]))end
local title=if raid.kind=="War" then "Turf war" else "Raid tip"
fitted(title,27,top+316,184,warning,pen,true)
label(raid.time,213,top+318,74,ink,face(28,true),1)
label(raid.time,211,top+316,74,cream,face(28,true),1)
line(26,top+356,272,top+351,warning,3)
line(38,top+359,116,top+354,warning,1.5)
paragraph(raid.place,33,top+364,241,ink,small,21,2)
paragraph(raid.place,30,top+361,241,ink,small,21,2)
paragraph(raid.place,31,top+362,241,cream,small,21,2)
end
if focus then
local x,y=M.point(v.sites[focus],geo)
local c=tone(a.owners[focus])
if not raid or focus~=raid.site then pin(x,y,10,c,a.moves[focus]>0)end
for _,dx in ipairs({-1,1})do
for _,dy in ipairs({-1,1})do
line(x+dx*17,y+dy*10,x+dx*17,y+dy*17,cream,3)
line(x+dx*17,y+dy*17,x+dx*10,y+dy*17,cream,3)
end
end
end
if v.mapPlayer then
local x,y=M.point(v.mapPlayer,geo)
local best,bx,by,sign
for _,d in ipairs({1,-1})do
for _,h in ipairs({-1,1})do
local tx,ty=x+87*d,y+56*h
if tx>65 and tx<787 and ty>top+32 and ty<top+641 then
local cost=0
if(tx<310 and ty<top+193)or(tx>655 and ty<top+165)or
(tx>533 and ty>top+548)or(raid and tx<305 and math.abs(ty-top-367)<74)then cost+=50000 end
for k,site in ipairs(v.sites)do
if site.retired or(v.known and not v.known[k])then continue end
local a,b=M.point(site,geo)
local gap=(a-tx)^2+2*(b-ty)^2
if gap<4500 then cost+=4500-gap end
end
if not best or cost<best then best,bx,by,sign=cost,tx,ty,d end
end
end
end
if bx then
for pass=1,2 do
local color=if pass==1 then ink else ice
line(x+sign*9,y+(by-y)*.14,bx-sign*34,by+6,color,if pass==1 then 7 else 3)
if pass==2 then label("You",bx-46,by-20,92,white,pen,.5)end
end
end
M.player(x,y,v.wallTime,line,dot)
end
local owner=if focus then a.owners[focus]else a.selectedOwner or a.order[1]
local summary,detail=transferSummary(a,v)
local function net(diff,x,y)
label(if diff==0 then "0" else string.format("%+d",diff),x,y,58,
if diff>0 then lime elseif diff<0 then rose else mist,face(31,2))
end
if not focus then
local i=table.find(a.order,owner)or 1
local last=#a.order-(if a.counts.Vacant==0 then 1 else 0)
for _,d in ipairs({-1,1})do
local id=a.order[i+d]
if id and i+d<=last then
local y=top+255+146*d
crest(id,872,y+15,16)
fitted(a.labels[id],903,y-4,257,tone(id),pen,true)
end
end
if i<=last then label(i.." / "..last,845,top+28,232,mist,pen)end
else
fitted(v.sites[focus].label,832,top+40,553,cream,marker,true)
end
local first,now=a.starting[owner],a.counts[owner]
local c=tone(owner)
local name=a.labels[owner]
local f=if span(name,marker)<=301 then marker else pen
crest(owner,832,top+252,26)
local run=fitted(name,874,top+225,305,c,f,true)
line(866,top+290,875+run,top+282,c,6)
line(882,top+293,875+run*.76,top+286,c,2)
dot(859,top+292,3,c)
dot(850,top+287,1.8,c)
local y=top+552
local function count(s,n,x)
local w=fitted(s,x,y,93,mist,bold)
label(tostring(n),x+w+12,y-9,58,cream,pen)
end
count("START",first,850)
line(991,y+14,1026,y+11,c,3)
line(1015,y+4,1026,y+11,c,3)
line(1013,y+21,1026,y+11,c,3)
count("NOW",now,1043)
local nw=fitted("NET",1213,y,96,mist,bold)
net(now-first,1213+nw+10,y)
fitted(summary,851,top+600,559,cream,face(31,2))
if a.partial then fitted("Earlier transfers are missing from this save.",851,top+642,564,mist,body)
elseif a.peak>=2 or a.counts.Vacant>0 then fitted(detail,851,top+642,564,mist,body)end
return true
end
local base=2
local left,top,right,bottom=452,61,1060,821
local edge=28
function M.settled(cam,p,t)
if t-(cam.start or 0)<=.25 then return false end
if cam.z==1 or p.x<left or p.x>right or p.y<top or p.y>bottom then return true end
return p.x>=left+edge and p.x<=right-edge and p.y>=top+edge and p.y<=bottom-edge
end
local familyX,familyY,spacing=138,196,41
local function snapshot(cam,t)
local p=math.clamp((t-cam.start)/.17,0,1)
p=p*p*(3-2*p)
return cam.fromX+(cam.left-cam.fromX)*p,cam.fromY+(cam.top-cam.fromY)*p,cam.fromZ+(cam.z-cam.fromZ)*p
end
function M.open(t,geo,player)
local x,y=152,190
if player and player.x and player.y then x,y=geo.project(player)end
return{x=math.clamp(x,0,304),y=math.clamp(y,0,380),z=1,
fromX=left,fromY=top,left=left,top=top,fromZ=1,start=t}
end
function M.navigate(cam,dx,dy,step,t)
local z=math.clamp(cam.z*(if step>0 then 2 elseif step<0 then .5 else 1),1,8)
if dx==0 and dy==0 and z==cam.z then return end
cam.x=math.clamp(cam.x+dx/(base*cam.z),0,304)
cam.y=math.clamp(cam.y+dy/(base*cam.z),0,380)
local u,v=cam.left+cam.x*base*cam.z,cam.top+cam.y*base*cam.z
if z~=cam.z then
cam.fromX,cam.fromY,cam.fromZ=snapshot(cam,t)
cam.start=t cam.z=z
end
cam.left=math.clamp(math.clamp(u,left+32,right-32)-cam.x*base*z,right-304*base*z,left)
cam.top=math.clamp(math.clamp(v,top+32,bottom-32)-cam.y*base*z,bottom-380*base*z,top)
end
local function pickRadiusSquared(z)
return(22/(z*base))^2
end
local function nearest(x,y,z,geo,sites,known)
local best,dist=nil,pickRadiusSquared(z)
for i,s in ipairs(sites)do
if s.retired or(known and not known[i])then continue end
local u,v=geo.project(s)
local d=(x-u)^2+(y-v)^2
if d<dist then best=i dist=d end
end
return best
end
function M.target(cam,geo,sites,known)
if cam.family or cam.away then return nil end
return nearest(cam.x,cam.y,cam.z,geo,sites,known)
end
local gap,row=26,39
function M.popup(v,cam,geo,canvas,pointer)
local r=v.mapSite
if not r or not v.mapCommands or cam.away and not cam.selected then return end
if canvas and not(canvas.active and canvas.focus==4)then return end
local a,b,z=snapshot(cam,v.wallTime or 0)
local u,d=geo.project(v.sites[r.id])
local px,py=a+u*base*z,b+d*base*z
if px<left or px>right or py<top or py>bottom then return end
local x1,y1,x2,y2=257,38,1069,820
if canvas then
local l,t=pointer.localPoint(canvas,4,39,26)
local h,k=pointer.localPoint(canvas,4,1561,815)
x1,y1,x2,y2=math.max(l,x1),math.max(t,y1),math.min(h,x2),math.min(k,y2)
if px<l-25 or px>h+25 or py<t-25 or py>k+25 then return end
end
local sign=if x2-px>=px-x1 then 1 else -1
local w=math.min(255,math.max(x2-px,px-x1)-gap)
local header=38+(if v.timeline then#v.timeline*47 else 0)
local h=header+row*#v.mapCommands
if w<144 or y2-y1<h then return end
local x=if sign>0 then px+gap else px-gap-w
local y=math.clamp(py-h*.42,y1,y2-h)
local q={id=r.id,owner=r.owner,px=px,py=py,x=x,y=y,w=w,h=h,sign=sign,head=header}
v.popup=q cam.popup=q
return q
end
function M.over(q,p)
if not q or not p or not p.free then return false end
local x,y=p.x-q.x,p.y-q.y
if x>=0 and x<=q.w and y>=0 and y<q.h then
return true,if y>=q.head then math.floor((y-q.head)/row)+1 else nil
end
local d=(p.x-q.px)*q.sign
if d<3 or d>gap+4 then return false end
local reach=math.min(1,(d+7)/gap)
local bound=q.py-q.y
return y>=bound*(1-reach)-12 and y<=bound+(q.h-bound)*reach+12
end
function M.otherPin(q,p,dt)
local id=p.free and p.hover and tonumber(p.hover:match("^pin:(%d+)$"))
if not id or id==q.id or(p.moved and not p.click)
or(p.x>=q.x and p.x<=q.x+q.w and p.y>=q.y and p.y<q.y+q.h)then
p.neighbor=nil
return false
end
local n=p.neighbor
if not n or n.from~=q.id or n.to~=id then
n={from=q.id,to=id,time=0}
p.neighbor=n
end
n.time+=math.min(dt,.05)
if not p.click and n.time<.12 then return false end
p.neighbor=nil
return true
end
local function flyout(v,image,line,label,face)
local q=v.popup
local x,y,w=q.x,q.y,q.w
local near=q.px+q.sign*gap
line(q.px+q.sign*9,q.py,near+q.sign*9,q.py,ink,6)
line(q.px+q.sign*9,q.py,near+q.sign*9,q.py,gold,2)
local function paint(l,t,h)
if not image("swipe",l-14,t-11,w+28,h+22,.99,ink)then
line(l,t+h*.5,l+w,t+h*.5,ink,h)
end
end
paint(x,y,38)
for n,e in ipairs(v.timeline or{})do paint(x,y+38+(n-1)*47,47)end
for n=1,#v.mapCommands do paint(x,y+q.head+(n-1)*row,row)end
label(v.mapSite.site,x+9,y+2,w-18,gold,face(24,2))
for n,e in ipairs(v.timeline or{})do
local t=y+38+(n-1)*47
label(e.name or e.label,x+9,t,w-18,white,face(20,2))
label(e.label,x+9,t+21,w*.61,cream,face(17))
label(e.age,x+w*.62,t+21,w*.35,mist,face(17),1)
end
for n,title in ipairs(v.mapCommands)do
local t=y+q.head+(n-1)*row
local hot=n==v.siteAction
if v.hit then v.hit("site:"..n,x,t,w,row)end
if hot then line(x+8,t+row-3,x+w*.77,t+row-6,gold,3)end
label(title,x+11,t+3,w-21,if hot then gold else white,face(24,2))
end
end
local function rowY(k)return familyY+(k-1)*spacing end
function M.sync(cam,p,families)
if not p then return end
p.free=false p.focus=nil p.hover=nil
if cam.family then
p.x,p.y=familyX,rowY(table.find(families,cam.family)or 1)
else
p.x,p.y=cam.left+cam.x*base*cam.z,cam.top+cam.y*base*cam.z
end
end
local function stepPin(cam,dx,dy,geo,sites,known,owners,families)
local id=cam.family
if id and dx<=0 then
local at=table.find(families,id)or 1
cam.family=families[math.clamp(at+dy,1,#families)]
return
end
local best,score
local here=if not id then M.target(cam,geo,sites,known)else nil
for i,s in ipairs(sites)do
if not known[i]or i==here then continue end
local u,v=geo.project(s)
local x,y=u-cam.x,v-cam.y
local along=dx*x+dy*y
local across=math.abs(dx*y-dy*x)
local cost
if id then
cost=if owners[i]==id then x*x+y*y else x*x+y*y+300000
elseif along>.001 then
cost=along+across*1.6+across*across/along
else continue end
if not score or cost<score then best,score=i,cost end
end
if not id and dx<0 and not best then
cam.family=families[math.clamp(math.round((cam.top+base*cam.z*cam.y-familyY)/spacing)+1,1,#families)]
elseif best then
local u,v=geo.project(sites[best])
cam.family=nil
M.navigate(cam,(u-cam.x)*base*cam.z,(v-cam.y)*base*cam.z,0,cam.start)
end
end
function M.move(cam,p,dx,dy,step,t,dt,geo,sites,known,owners,families)
if p and p.free and p.drag and cam.z>1 then
cam.family,cam.away=nil,true
cam.left=math.clamp(cam.left+(p.dragX or 0),right-304*base*cam.z,left)
cam.top=math.clamp(cam.top+(p.dragY or 0),bottom-380*base*cam.z,top)
cam.start=t-.18
return
end
if dx~=0 or dy~=0 then
cam.away=nil
stepPin(cam,dx,dy,geo,sites,known,owners,families)
M.sync(cam,p,families)
elseif p and p.free then
local x,y=p.x,p.y
local k=math.round((y-familyY)/spacing)+1
cam.family=if x>=22 and x<=246 then families[k]else nil
cam.away=x<left or x>right or y<top or y>bottom
if not cam.away then
local l,b,z=snapshot(cam,t)
cam.x=math.clamp((x-l)/(base*z),0,304)
cam.y=math.clamp((y-b)/(base*z),0,380)
if z==cam.z and z>1 and step==0 then
local speed=math.min(dt,.05)*14
local function pan(at,lo,hi)
return(math.max(0,lo+edge-at)-math.max(0,at-hi+edge))*speed
end
cam.left=math.clamp(l+pan(x,left,right),right-304*base*z,left)
cam.top=math.clamp(b+pan(y,top,bottom),bottom-380*base*z,top)
cam.x,cam.y=(x-cam.left)/(base*z),(y-cam.top)/(base*z)
end
end
end
if step~=0 then
M.navigate(cam,0,0,step,t)
if p and not p.free then M.sync(cam,p,families)end
end
end
local function cursor(x,y,t,line,dot,active)
local r=if active then 14+math.sin(t*5)else 11
for _,d in ipairs({-1,1})do
for _,v in ipairs({-1,1})do
local tx,ty=x+d*r,y+v*r
line(tx,ty+v*2,tx-d*9,ty+v*2,ink,6)
line(tx,ty,tx,ty-v*8,ink,6)
line(tx,ty,tx-d*9,ty+v,white,3)
line(tx,ty,tx+d,ty-v*8,gold,3)
end
end
dot(x,y,4,ink)dot(x,y,2.4,gold)
end
local function say(v,label,face,width,paragraph,colors,dot,line)
local title,tag,text,copy=face(32,2),face(25,2),face(21),face(19)
local a=v.atlas
local function write(s,x,y,w,c,f,align)
if s==nil or s=="" then return end
label(s,x,y,w,c,f,align)
end
local function fit(s,x,y,w,c,f)
if width and width(s,f)>w then f=face(23,2)end
write(s,x,y,w,c,f)
end
local function body(s,y,c,n)
if not s or s=="" then return end
if paragraph then paragraph(s,1081,y,328,c or cream,text,26,n or 2)
else write(s,1081,y,328,c or cream,text)end
end
local function link(id,s,y,active)
if v.hit then v.hit(id,1076,y-5,338,39)end
if active then dot(1084,y+15,5,gold)end
fit(s,1101,y,308,if active then gold else white,tag)
end
local function field(s,value,y)
write(s,1081,y,207,cream,face(23,2))
write(tostring(value),1291,y+3,118,white,text,1)
end
for k,id in ipairs(a.order)do
if id=="Vacant" and a.counts[id]==0 then continue end
local y=rowY(k)
local selected=a.selectedOwner==id
local color=colors[id]or mist
dot(39,y,6,color)
fit(a.labels[id],57,y-16,186,color,tag)
if id~="Vacant" and v.hit and not(v.order or v.team)then v.hit("family:"..id,22,y-20,224,40)end
if selected and v.familyTip then
local g=v.familyTip
line(245,y,261,y,color,3)
for n,row in ipairs({{"Funds",g.fundsText},{"Sites",a.counts[id]},{"Members",g.members}})do
local ty=y-44+(n-1)*31
write(row[1],272,ty,91,cream,face(23,2))
write(tostring(row[2]),365,ty+2,76,white,copy,1)
end
end
end
write("Map Key",29,649,260,gold,tag)
M.player(46,705,v.wallTime,line,dot,true)
write("You",76,692,275,white,text)
dot(46,749,10,white)dot(46,749,7,ink)
write("Changed hands",76,737,238,cream,text)
write("!",31,775,30,rose,title,.5)
write("Turf war",76,782,238,cream,text)
local r=v.mapSite
if not r then return end
if paragraph then paragraph(r.site,1081,111,328,white,title,36,2)
else write(r.site,1081,111,328,white,title)end
fit(r.label,1081,191,328,colors[r.owner]or mist,tag)
write(r.distance,1081,228,328,white,text)
local q=v.order
if q then
write("Order raid",1081,286,328,gold,title)
field("Crew reserves","$"..q.funds,344)
field("Deployment","-$"..q.price,389)
field("After deployment","$"..(q.funds-q.price),434)
if q.extra and q.extra>0 then field("Extra guard posts","+"..q.extra,470)end
if q.message then body(q.message,507,rose,6)
else
body("Your crew attacks immediately. Join them within six minutes or let them fight on their own.",507,white,5)
link("raid:send","Send raid",669,true)
end
link("raid:cancel","Cancel",720,false)
return
end
local team=v.team
if team then
write("Assign Crew",1081,277,328,gold,title)
if team.n==0 then
write(team.title,1081,333,328,white,tag)
body(team.hint,378,mist,5)
return
end
for j,row in ipairs(team.rows)do
link("post:"..(team.first+j-1),row.label,328+40*(j-1),row.active)
end
local c=team.compare
if c then
if c.from then fit(c.from,1081,609,328,mist,tag)end
field("Income","$"..c.before.income.." > $"..c.after.income,642)
field("Defense",c.before.defense.." > "..c.after.defense,680)
end
if team.msg then body(team.msg,724,if team.confirm then gold else cream,3)end
if v.primary then link("post:apply",v.primary,810,true)end
return
end
if v.timeline and not v.popup then
write("Site history",1081,280,328,gold,title)
for k,e in ipairs(v.timeline)do
local y=338+(k-1)*72
fit(e.name or e.label,1081,y,328,white,tag)
write(e.label,1081,y+31,185,colors[e.owner]or mist,copy)
write(e.age,1270,y+31,139,cream,copy,1)
end
link("site:1","GPS site",786,true)
return
end
write("Site leader",1081,284,328,cream,tag)
body(r.leader,319,white,3)
field("Income","$"..r.rate,407)
if v.progress then body(v.progress,455,gold,2)body(v.exit,507,cream,3)
elseif r.status~="" then body(r.status.."  "..(r.timing or ""),455,gold,2)end
if v.seeking==r.id and not v.progress then
body("Listen at meetings or ask an ally from this gang.",511,cream,3)
end
if v.siteAction and not v.popup then
for j,name in ipairs(v.mapCommands)do link("site:"..j,name,589+43*(j-1),v.siteAction==j)end
if v.warning then body(v.warning,762,rose,3)end
end
end
function M.explore(v,rect,line,dot,image,label,face,geo,colors,_,_,_,_,control,width,paragraph)
local cam,t=v.explore,v.wallTime or 0
local l,b,z=snapshot(cam,t)
z*=base
if not image("terrain",l,b,304*z,380*z,1,nil,left,top,right,bottom)and not v.fog then
for _,p in ipairs(geo.coastline)do
for j=3,#p,2 do
local x1,y1,x2,y2=l+p[j-2]*z,b+p[j-1]*z,l+p[j]*z,b+p[j+1]*z
if math.min(x1,x2)>=left and math.max(x1,x2)<=right and math.min(y1,y2)>=top and math.max(y1,y2)<=bottom then
line(x1,y1,x2,y2,gold,1.6)
end
end
end
end
local focus=v.mapSite and v.mapSite.id
local dist=not focus and not cam.family and not cam.away and pickRadiusSquared(cam.z)
local fx,fy
local r=math.min(11,3+z*.69)
for i,s in ipairs(v.sites)do
if s.retired or(v.known and not v.known[i])then continue end
local u,d=geo.project(s)
if dist then
local gap=(cam.x-u)^2+(cam.y-d)^2
if gap<dist then focus,dist=i,gap end
end
local x,y=l+u*z,b+d*z
if focus==i then fx,fy=x,y end
if x<left or x>right or y<top or y>bottom then continue end
local owner=v.atlas.owners[i]
if v.atlas.moves[i]>0 then dot(x,y,r+3,white)end
dot(x,y,r+1.9,ink)dot(x,y,r,colors[owner]or cream)
if cam.family==owner then line(x-6,y-r-6,x+6,y-r-6,cream,3)end
if v.hit and not(v.order or v.team)then v.hit("pin:"..i,x-11,y-11,22,22)end
if v.conflict and v.conflict.site==i then
label("!",x-13,y-41,26,rose,face(30,2),.5)
elseif i==v.seeking then
label("?",x-13,if y<top+42 then y+12 else y-41,26,gold,face(28,2),.5)
end
end
if v.mapPlayer then
local u,d=geo.project(v.mapPlayer)
local x,y=l+u*z,b+d*z
if x>=left and x<=right and y>=top and y<=bottom then M.player(x,y,t,line,dot)end
end
if fx and fx>=left and fx<=right and fy>=top and fy<=bottom then
local ring=r+6
for i=0,13 do
local angle=i*math.pi/7
dot(fx+ring*math.cos(angle),fy+ring*math.sin(angle),if i%3==0 then 2.7 else 1.9,gold)
end
end
image("tag2",26,17,207,105,1)
label(cam.z.."x",281,43,67,gold,face(29,2))
local span=z*geo.unit*2000/cam.z
line(339,72,339+span,72,gold,3)
label(if cam.z==1 then "2 km" elseif cam.z==2 then "1 km" elseif cam.z==4 then "500 m" else "250 m",322,38,114,cream,face(21),.5)
say(v,label,face,width,paragraph,colors,dot,line)
if v.popup then flyout(v,image,line,label,face)end
if not v.pointer and not cam.family then cursor(l+cam.x*z,b+cam.y*z,t,line,dot,focus)end
end
return M
end)()

local Broadcast=(function()
local white={.953,.917,.821}
local ink={.05,.043,.034}
local red={.74,.1,.035}
local elapsed,last,aim,held
local function point(y,dot,line,image)
local x0,y0=167,372
local wx,wy=266,y+7
local x,z=232-(y-216)*.08,(y0+wy)*.5+23
for i=1,2 do
local c=if i==1 then white else ink
local a,b=if i==1 then 23 else 20,if i==1 then 19 else 16
line(x0,y0,x,z,c,2*a)
dot(x,z,a,c)
line(x,z,wx,wy,c,2*b)
dot(wx,wy,b,c)
end
dot(x0,y0,21,ink)
local function folds(ax,ay,bx,by,upper)
local dx,dy=bx-ax,by-ay
local length=math.sqrt(dx*dx+dy*dy)
local u,v=-dy/length*.57,dx/length*.57
local function brush(t,h,r,k,w)
line(ax+t*dx+h*u,ay+t*dy+h*v,ax+r*dx+k*u,ay+r*dy+k*v,white,w*.57)
end
if upper then
brush(.03,-29,.82,-31,5)
brush(.21,-22,.78,-30,3)
brush(.21,30,.67,14,7)
brush(.35,26,.77,26,3)
brush(.44,14,.92,30,3)
else
brush(.04,27,.91,23,4)
brush(.11,-25,.65,-23,4)
brush(.25,-22,.07,-3,5)
brush(.32,-9,.08,-5,2)
brush(.7,-25,.83,26,3)
for j=1,3 do
local t=.72-j*.1
dot(ax+t*dx+15*u,ay+t*dy+15*v,1.6,white)
end
end
end
folds(x0,y0,x,z,true)
folds(x,z,wx,wy,false)
if not image("news-hand",255,y-18,73,50,1)then
line(260,y+8,285,y+3,white,22)
line(279,y+3,323,y,white,8)
end
end

local left,right=351,1320
local top,bottom=155,752
local span=right-left
local function wrap(s,font,width)
local lines={}
local line=""
local function append(word)
local candidate=if line=="" then word else line.." "..word
if width(candidate,font,true)<=span then line=candidate return end
if line~="" then table.insert(lines,line)end
line=word
if width(word,font,true)>span then
line=""
for ch in word:gmatch("[%z\1-\127\194-\244][\128-\191]*")do
if width(line..ch,font,true)>span then table.insert(lines,line)line="" end
line..=ch
end
end
end
for word in s:gmatch("%S+")do append(word)end
if line~="" then table.insert(lines,line)end
return lines
end

local recent={}
local cursor=1
local function typeset(heading,text,headline,copy,width,headlineSize,copySize)
for _,item in ipairs(recent)do
if item.heading==heading and item.text==text
and item.h==headlineSize and item.c==copySize then
return item.headings,item.lines
end
end
local headings,lines=wrap(heading,headline,width),wrap(text,copy,width)
if#text+#heading<=2048 then
recent[cursor]={heading=heading,text=text,headings=headings,lines=lines,h=headlineSize,c=copySize}
cursor=cursor%12+1
end
return headings,lines
end

return function(v,rect,dot,line,label,face,paragraph,width,image,translate)
translate=translate or function(s)return s end
image("tag4",10,44,253,101,1)
local body=image("news",-12,231,314,326,1)
local shown=image("newsprint",271,6,1148,820,1)
local black=if shown then ink else white
local accent=if shown then red else white
if not shown or not image("mast",left,56,615,63,1)then
label("THE VICE DISPATCH",left,59,615,black,face(43,2),nil,true)
end
local fine,headline,copy,link=face(19,2),face(35,2),face(21),face(22,2)
local first=v.first or 1
local total=v.total or#v.news
local active=if total==0 then 0 else first+v.history-1
label("Recent activity",978,56,208,black,fine,1)
label(active.." "..translate("of").." "..total,978,80,208,black,face(30,2),1,true)
line(left,132,right,132,black,3.6)
line(left,139,right,139,black,1.25)
if not v.news[v.history]then
last=nil
label("No activity yet",left,205,span,black,face(37,2))
return
end
local pointer=v.pointer
local hot=if pointer and pointer.free then pointer.hover else nil
local scroll=v.newsScroll or{}
v.newsScroll=scroll
local headlineSize,copySize=width("Dispatch",headline,true),width("Dispatch",copy,true)
if scroll.headlineSize~=headlineSize or scroll.copySize~=copySize then
scroll.headlineSize,scroll.copySize=headlineSize,copySize
scroll.layout={}
end
local entries=scroll.layout
local leading=27
for i,story in ipairs(v.news)do
local title=story.headline or story.place or story.who or ""
local topic=story.topic or story.who or ""
local place=story.place or story.who or ""
local byline=string.upper(translate(topic))
if place~="" and place~=topic and place~=title then byline..="    /    "..translate(place)end
local text=translate(story.body or "")
if story.context then text..="  "..translate(story.context)end
local heading=translate(title)
local row=entries[i]
if not row or row.heading~=heading or row.text~=text then
local headings,lines=typeset(heading,text,headline,copy,width,headlineSize,copySize)
row={heading=heading,text=text,headings=headings,lines=lines}
entries[i]=row
end
local actions=i==v.history and(v.earlier or v.linkedStory)
local header=25+40*#row.headings
local fixed=header+(if actions then 41 else 0)
local offset=0
if i==v.history then
local capacity=math.max(1,math.floor((bottom-top-fixed)/leading))
scroll.max=math.max(0,#row.lines-capacity)
scroll.line=math.clamp(scroll.line or 0,0,scroll.max)
offset=scroll.line
end
row.id,row.byline,row.age="news:"..(first+i-1),byline,story.age or ""
row.header,row.offset,row.actions=header,offset,actions
row.height=fixed+leading*(#row.lines-offset)
end
for i=#entries,#v.news+1,-1 do entries[i]=nil end
local function arrow(id,x,dir,enabled)
local c=if hot==id and enabled then accent else black
local a=if enabled then 1 else .23
line(x-14,91-6*dir,x,91+6*dir,c,4,a)
line(x,91+6*dir,x+14,91-6*dir,c,4,a)
if enabled and v.hit then v.hit(id,x-30,62,60,60)end
end
arrow("news:up",1242,-1,active>1 or scroll.line>0)
arrow("news:down",1309,1,active<total or scroll.line<scroll.max)
local range=if total>1 then total-1 else scroll.max
if range>0 then
local pos=if total>1 then active-1 else scroll.line
local x,h=1352,bottom-top
local size=math.max(40,h/(range+1))
local y=top+(h-size)*pos/range
local focus=hot=="news:rail" or(pointer and pointer.newsGrab)
scroll.rail={x=x,y=top,h=h,size=size,thumb=y,range=range}
line(x,top,x,bottom,black,if focus then 3 else 2,.48)
for _,endY in ipairs({top,bottom})do line(x-6,endY,x+6,endY,black,2,.67)end
local half=if focus then 10 else 7
rect(x-half,y,half*2,size,accent,1)
for d=-5,5,5 do line(x-half+3,y+size/2+d,x+half-3,y+size/2+d,if shown then white else ink,1.5)end
if v.hit then v.hit("news:rail",x-22,top-6,44,h+12)end
else scroll.rail=nil end
local gap=25
local start=v.history
local used=entries[start].height
while start>1 do
local room=bottom-top-used-gap
if v.history<#entries and(start<v.history or room-entries[start-1].height<115)then break end
if entries[start-1].height>room then break end
start-=1
used+=entries[start].height+gap
end
local y=top
local selected,hovered
for i=start,#entries do
local row=entries[i]
local actions=row.actions
local available=bottom-y-row.header-(if actions then 41 else 0)
local count=math.min(#row.lines-row.offset,math.floor(available/leading))
if count<math.min(1,#row.lines)then break end
if i>start then line(left,y-13,right,y-13,black,1.15)end
local y0=y
local mark=y+43
if i==v.history then selected=mark end
if hot==row.id then hovered=mark end
if i==v.history then
line(left-17,mark-13,left-22,mark+13,accent,4)
line(left-10,mark-11,left-15,mark+12,accent,2)
elseif hot==row.id then
line(left-12,mark-10,left-16,mark+10,black,3,.68)
end
label(row.byline,left,y,span-149,black,fine,nil,true)
label(row.age,right-145,y,145,black,fine,1,true)
y+=25
for _,s in ipairs(row.headings)do
label(s,left,y,span,black,headline,nil,true)
y+=40
end
for j=row.offset+1,row.offset+count do
label(row.lines[j],left,y,span,black,copy,nil,true)
y+=leading
end
if v.hit then v.hit(row.id,left-25,y0-5,span+25,y-y0+5)end
if actions then
local function action(id,title,x,w,on)
local focus=if hot=="news:earlier" or hot=="news:person" then hot==id else on
label(title,x,y+6,w,black,link)
if focus then image("swipe",x,y+31,math.min(w,width(title,link)),5,1,accent)end
if v.hit then v.hit(id,x,y,w,40)end
end
local showPerson=v.linkedStory and(v.newsAction or not v.earlier)
local personWidth=math.clamp(width("View person",link)+10,122,257)
if v.earlier then
local earlierWidth=math.clamp(width("Earlier report",link)+10,125,249)
action("news:earlier","Earlier report",left,earlierWidth,not showPerson)
label(v.earlier,left+earlierWidth+9,y+8,span-earlierWidth-32-(if v.linkedStory then personWidth else 0),black,fine)
end
if v.linkedStory then action("news:person","View person",if v.earlier then right-personWidth else left,personWidth,showPerson)end
y+=41
end
y+=gap
end
local target=math.clamp(hovered or selected or 218,190,602)
local t=v.wallTime or 0
if not last or t<last or t-last>.25 then aim=target elapsed=nil
elseif held~=active then elapsed=t end
if elapsed then
local s=math.clamp((t-elapsed)/.32,0,1)
target+=45*math.sin(math.pi*s)
end
aim+=(target-aim)*(1-math.exp(-19*math.max(0,t-(last or t))))
last=t held=active
if body then point(aim,dot,line,image)end
end
end)()

local CrewName=(function()
local Name={}
local limit=22
local rows={"1234567890","QWERTYUIOP","ASDFGHJKL'","ZXCVBNM-.,","!@$&()_+?="}
local actions={"Case","Space","Backspace","Cancel","Save"}
local last=#rows+1

function Name.clean(value)
if type(value)~="string" then return "" end
local s=value:gsub("[^%w '.,!@$&()_+?=%-]",""):gsub(" +"," "):gsub("^ ","")
return(s:sub(1,limit):gsub(" $",""))
end

function Name.open(currentName)
return{text=if currentName=="Your crew" then "" else Name.clean(currentName),
row=2,col=1,upper=true}
end

local function edit(s,key)
if key=="Cancel" then return false end
if key=="Save" then
local text=Name.clean(s.text)
if text~="" then return text end
s.warning=if s.pet then "Enter a name first" else "Enter a crew name first"
elseif key=="Case" then s.upper=not s.upper
elseif key=="Backspace" then
s.text=s.text:sub(1,-2)
s.warning=nil
else
if key=="Space" then key=" " end
if key==" " and(s.text=="" or s.text:sub(-1)==" ")then return nil end
if#s.text>=(if s.pet then 18 else limit)then
s.warning="Name is full"
else
s.text..=key
s.warning=nil
end
end
return nil
end

local function keyAt(s,row,col)
if row==last then return actions[col]end
local key=rows[row]:sub(col,col)
return if s.upper then key else key:lower()
end

function Name.navigate(s,dx,dy,enter)
if enter then return edit(s,keyAt(s,s.row,s.col))end
local row=(s.row-1+dy)%last+1
if row==last and s.row~=last then
s.side=(s.col-1)%2
s.col=math.ceil(s.col/2)
elseif row~=last and s.row==last then
s.col=2*s.col-1+s.side
end
s.row=row
s.col=(s.col-1+dx)%(if row==last then#actions else#rows[row])+1
return nil
end

function Name.draw(s,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,image,hit)
local limit=if s.pet then 18 else limit
local x,w=120,1200
label(s.warning or "Select letters below",x+23,146,w-54,
if s.warning then pink else muted,face(26,2))
if image then
image("swipe",x+20,261,math.max(120,34*#s.text),10,.95,pink)
image("swipe",x+19,270,math.max(85,20*#s.text),3,.87,pink)
end
label(if s.text=="" then(if s.pet then "Guard dog" else "Your crew")else s.text,x+24,209,w-200,
if s.text=="" then muted else white,face(37,true),0,s.text~="")
label(tostring(#s.text).." / "..limit,x+w-144,220,120,
if#s.text==limit then pink else muted,face(20,true),1)
local letters,commands=face(31,3),face(24,3)
for row=1,last do
local command=row==last
local count=if command then#actions else#rows[row]
local step=(w+8)/count
local y=296+(row-1)*74+(if command then 12 else 0)
for col=1,count do
local key=keyAt(s,row,col)
local selected=row==s.row and col==s.col
local left=x+(col-1)*step
if s.pet and hit then hit("key:"..row..":"..col,left,y,step,70)end
if selected then
if image then image("burst",left+4,y-5,step-17,79,.8,pink)end
line(left+21,y+61,left+step-19,y+56,white,3)
end
local drift=if command then 0 else(row*5+col*7)%9-4
local color=if selected then white elseif key=="Save" then mint
elseif command then lilac else white
label(key,left+8,y+11+drift,step-24,color,if command then commands elseif key:match("^%p$")then face(34,true)else letters,.5)
end
end
end

return Name
end)()

local Crew=(function()
return function(C,S)
local loadModule=require
local upgrade=Upgrades or loadModule("./upgrades")
local pocket=if Extended then Extended.circumstances else loadModule("./circumstances")
local M={limit=12,upgrades=upgrade,capacity=upgrade.capacity}
local duty=if Extended then Extended.duty else loadModule("./duty")
local gear=if Extended then Extended.guardGear else loadModule("./guardgear")
duty.install(M,S)
gear(M,S,C)
local wage,signing=8,50
local function cycleWage(w)return if w.options and w.options.sbWages then 0 else wage end
local crew=C.player
local function name(p)
return if S.displayName then S.displayName(p)else p.name
end
local function manager(b)
if b.owner==crew and b.head.originCrew and not b.head.fallen then return b.head end
return nil
end
function M.find(w,id)
for n,p in ipairs(w.crew or{})do if p.uid==id then return p,0,n end end
for i,b in ipairs(w.bases)do if b.head.uid==id and manager(b)then return b.head,i end end
return nil
end
M.palette={
{"Mint",0x5EF5C4},{"Coral",0xFF816B},{"Sky",0x6AC6FF},{"Violet",0xCA9DFF},
{"Gold",0xFFD258},{"Rose",0xFF94C0},{"Lime",0xB0E65B},{"Pearl",0xECE4D0},
}
M.marks={
{"Pennant",{"hexagon",0x7F,0x7E,0x7C,0x7E,0x7F,0x60,0x60,0x60}},
{"Bolt",{"shield",0x0E,0x1C,0x38,0x7E,0x3C,0x18,0x30,0x20}},
{"Anchor",{"circle",0x18,0x24,0x18,0x7E,0x18,0x99,0x7E,0x18}},
{"Skull",{"rounded",0x3C,0x7E,0xFF,0x99,0x99,0xFF,0x5A,0x5A}},
{"Eye",{"hexagon",0x00,0x3C,0x66,0x99,0x99,0x66,0x3C,0x00}},
{"Star",{"circle",0x18,0x18,0x7E,0xFF,0x3C,0x3C,0x66,0x42}},
}
M.looks={
{"Mixed"},
{"Streetwear","0x2D0764B63AE0CB7E","0xDA38B803052ADE88"},
{"Hip-hop","0xCB497456903293DE","0x09BA59DF13C72376"},
{"Downtown","0xF469F100A0C99134","0x3BB7CAE8B80323BC"},
{"Nightlife","0x5811C7659F82FBAB","0xD7BEF0BF9AEDC957"},
{"Formal","0x37E46824DE0001A9","0x05FE32FB3876D61D"},
{"Sportswear","0x8663B8E201A1154E","0x5398651FC7A6673A"},
}
M.styles={"Original"}
for i=2,#M.looks do M.styles[i]=M.looks[i][1]end
table.insert(M.styles,"Crew look")
M.options={
{key="crewColor",label="Color",items=M.palette},
{key="crewMark",label="Emblem",items=M.marks},
{key="crewLook",label="Crew look",items=M.looks},
{key="crewDress",label="Recruits",items={{"Keep original looks"},{"Follow crew look"}}},
}
function M.rgb(hex)
return{bit32.rshift(hex,16)/255,bit32.extract(hex,8,8)/255,bit32.band(hex,255)/255}
end
function M.identity(w)
local g=C.groups[crew]
g.hex=(M.palette[w.crewColor]or M.palette[1])[2]
g.tint=M.rgb(g.hex)
g.crest=(M.marks[w.crewMark]or M.marks[1])[2]
g.uniform=if M.looks[w.crewLook]then w.crewLook else 1
g.matchRecruits=w.crewDress==2
local pair=M.looks[g.uniform]
g.outfits=if g.uniform>1 then{pair[2],pair[3]}else nil
end
function M.uniform(owner,model)
local g=C.groups[owner]
if owner~=crew or not g.outfits then return model end
return g.outfits[if C.womanModel(model)or model==g.outfits[2]then 2 else 1]
end
local function look(p)
local g=C.groups[crew]
if p.style==#M.styles or(not p.style and g.matchRecruits)then return g.uniform or 1 end
return if M.looks[p.style]then p.style else 1
end
function M.model(p,ambient)
local pool=if C.isWoman(p)then C.women[crew]else C.groups[crew].models
local choice=look(p)
if choice>1 then return M.looks[choice][if C.isWoman(p)then 3 else 2]end
local id=type(p.guardModel)=="string" and p.guardModel:upper()
if id and#id==18 and id:match("^0X%x+$")then
local hash="0x"..id:sub(3)
local gang=C.groups[p.originCrew]
if C.womanModel(hash)or C.members[hash]or ambient[id]or table.find(pool,hash)
or gang and gang.models and table.find(gang.models,hash)then return hash end
end
local n=if pool==C.women[crew]then#pool else#pool-#C.women[crew]
return pool[1+p.uid%n]
end
function M.dress(p,h,model,call,ambient)
if M.model(p,ambient):upper()~=model:upper()then return end
local choice=look(p)
local key=if choice==1 then "guardOutfit" elseif choice==2 then "streetOutfit" elseif choice==3 then "hipOutfit" else "outfit"..choice
local preset=p[key]
local function valid(n)return type(n)=="number" and n>0 and n<0xffffffff and n%1==0 end
if key=="guardOutfit" then
if not p.guardModel then p.guardModel=model:upper()end
if type(p.guardModel)~="string" or p.guardModel:upper()~=model:upper()then return end
end
if valid(preset)then
call("PED::_SET_PRESET_OUTFIT_FOR_PED","h,u32->b",h,preset)
else
local n=call("PED::_GET_EQUIPPED_OUTFIT_FOR_PED","h->u32",h)
if valid(n)then p[key]=n end
end
end
M.arms={{label="Standard kit"},{label="Girardi AZ1200",hash=0x2E40179C,rounds=40,price=400},
{label="Vom Feuer VF5",hash=0x9B877501,rounds=150,price=600},
{label="Duke 556",hash=0x298D4E30,rounds=180,price=900}}
function M.cost(p,index)
local item=M.arms[index]
if not item or not item.price or bit32.btest(p.arsenal or 0,2^index)then return 0 end
return item.price
end
function M.kitQuote(w,index)
local rows=M.list(w)
local price,buy=0,0
local f=w.families[crew]
local fields={index,f.funds}
for _,row in ipairs(rows)do
local p=row.person
local n=M.cost(p,index)
if n>0 then price+=n buy+=1 end
table.insert(fields,p.uid)
table.insert(fields,n)
end
local why=if upgrade.included(w,index)then "Already included. Select Crew issue."
elseif#rows==0 then "Hire someone first."
elseif S.guard and S.guard.active()then "Dismiss your bodyguard before changing all kits."
elseif price>f.funds then "Not enough crew reserves." else nil
return{rows=rows,price=price,buy=buy,key=table.concat(fields,","),why=why}
end
function M.kit(w,index,quote,save)
local item=M.arms[index]
if not item then return false,"Choose a kit." end
local q=M.kitQuote(w,index)
if q.why then return false,q.why end
if q.key~=quote then return false,"Roster or reserves changed. Review the total again." end
local f=w.families[crew]
local funds,change,reason=f.funds,f.change,f.reason
if q.price>0 then S.bank.post(f,-q.price,"Crew kits")end
for _,row in ipairs(q.rows)do
local p=row.person
row.arm,row.bits=p.arm,p.arsenal
p.arm=index
if item.price then p.arsenal=bit32.bor(p.arsenal or 0,2^index)end
end
if not save or not save(true)then
for _,row in ipairs(q.rows)do row.person.arm,row.person.arsenal=row.arm,row.bits end
f.funds,f.change,f.reason=funds,change,reason
return false,"Could not save. No kits changed."
end
return true,item.label.." ready for "..#q.rows.." hires."
end
function M.identityChoice(w,row,index,save)
local option=M.options[row]
if not option or not option.items[index]then return false,"Choose a setting." end
local old=w[option.key]
w[option.key]=if index==1 then nil else index
if not save or not save(true)then
w[option.key]=old
return false,"Could not save. No change made."
end
M.identity(w)
return true,option.label.." saved."
end
function M.equip(w,p,key,index,save)
local current,site=M.find(w,p.uid)
local item=if key=="style" then M.styles[index]elseif key=="arm" then M.arms[index]else nil
if not item or current~=p or site~=0 or p.fallen or S.guard and S.guard.active(p.uid)==p.uid then
return false,"Choose an off-duty reserve."
end
if key=="arm" and upgrade.included(w,index)then return false,"Already included. Select Crew issue." end
local cost=if key=="arm" then M.cost(p,index)else 0
local f=w.families[crew]
if cost>f.funds then return false,"Not enough crew reserves." end
local funds,change,reason,old,bits=f.funds,f.change,f.reason,p[key],p.arsenal
if cost>0 then
S.bank.post(f,-cost,item.label)
p.arsenal=bit32.bor(bits or 0,2^index)
end
p[key]=index
if not save or not save(true)then
f.funds,f.change,f.reason,p[key],p.arsenal=funds,change,reason,old,bits
return false,"Could not save. No change made."
end
return true,if key=="arm" then item.label.." ready for bodyguard duty." else item.." selected for the next call."
end
function M.list(w)
local rows={}
for _,p in ipairs(w.crew or{})do table.insert(rows,{person=p,site=0})end
for i,b in ipairs(w.bases)do
if manager(b)then table.insert(rows,{person=b.head,site=i})end
end
table.sort(rows,function(a,b)return a.person.uid<b.person.uid end)
return rows
end

local function busy(w,i)
return(w.war and w.war.site==i)or(w.plan and w.plan.site==i)or(w.claim and w.claim.site==i)
end
local function present(id)return S.stillHere and S.stillHere(id)end
local function candidate(w,r)
if not r or not r.uid or r.uid<=0 or r.status=="Dead" or r.status=="Wounded" or r.waiting then
return nil,"Unavailable."
end
local id,owner=r.uid,r.owner
local civil=owner=="Civilian"
local bond
if civil then
if r.role~="Local" or not r.name or r.name=="" or r.name=="Stranger" or r.name=="Club dancer" then
return nil,"Only named locals can join."
end
if r.status~="Met" then return nil,"Meet this person first." end
if S.hostile and S.hostile(id)then return nil,"They still hold a grudge." end
else
if owner==crew then
return nil,if r.status=="Departed" then "Left your crew." else "Already in your crew."
end
if not w.families[owner]then return nil,"Unavailable." end
bond=S.peaceful and S.peaceful(id)
if not bond then return nil,"Make peace at a reunion first." end
end
if w.job and w.job.uid==id or w.event and(w.event.person==id or w.event.friend==id)
or not civil and present(id)then return nil,"Wait until the encounter ends." end
local count=0
for _,p in ipairs(w.crew or{})do
if p.uid==id then return nil,"Already in your crew." end
count+=1
end
local pool,slot
for i,b in ipairs(w.bases)do
if b.head.uid==id then return nil,"Already holds a senior post." end
if manager(b)then count+=1 end
for n,p in ipairs(b.vets or{})do
if p.uid~=id then continue end
if b.owner~=owner or busy(w,i)or pool then return nil,"Still on duty." end
pool,slot=b.vets,n
end
end
if count>=M.capacity(w)then return nil,"Your crew is full." end
for n,p in ipairs(w.displaced or{})do
if p.uid~=id then continue end
if p.family~=owner or pool then return nil,"Still on duty." end
pool,slot=w.displaced,n
end
if not civil and not pool then return nil,"No longer in touch." end
local p=if pool then pool[slot]else S.identity(w,owner,id)
if p.fallen or p.due then return nil,"Unavailable." end
local eager=S.enabled and S.enabled(w,"income")and pocket.eager(w,id)
return p,nil,pool,slot,if bond=="Ally" or eager then 2 else 1
end
function M.offer(w,r)
local p,reason,_,_,trust=candidate(w,r)
if not p then return nil,reason end
local preview=table.clone(p)
preview.originCrew=r.owner
preview.trust=trust
if r.owner=="Civilian" then preview.name=r.name end
return preview
end
local function reserve(w,p,why)
w.crew=w.crew or{}
table.insert(w.crew,p)
if S.onCrew then S.onCrew(p,0,why)end
end
local function say(w,text)
S.say(w,"Crew",text)
return true,text
end
function M.hire(w,r)
local p,why,pool,n,trust=candidate(w,r)
if not p then return false,why end
if pool then
table.remove(pool,n)
if pool==w.displaced and#pool==0 then w.displaced=nil end
else p.name=r.name end
S.forgetLocal(w,p.uid)
p.originCrew=r.owner
p.trust=trust
p.trustProgress=nil
if p.look then p.guardModel=p.look end
if S.hired then S.hired(p)elseif S.retireRival then S.retireRival(p)end
p.family,p.origin,p.look,p.tier,p.grudge=nil,nil,nil,nil,0
p.oldRank,p.rankAt=nil,nil
reserve(w,p,"Joined")
w.signingFees=(w.signingFees or 0)+signing
return say(w,name(p).." joined. $"..signing.." from operation income, then $"..cycleWage(w).." per cycle.")
end
function M.release(w,id)
if S.runs and S.runs.busy(w,id)then return false,"On a delivery. Wait for the courier to return." end
local p,_,n=M.find(w,id)
if not p then return false,"Select a recruit." end
if not n then return false,"Recall this manager first." end
if S.guard and S.guard.active(id)==id then return false,"Dismiss this bodyguard first." end
if present(id)then return false,"Wait until the encounter ends." end
p.guardReturn,p.guardStance=nil,nil
table.remove(w.crew,n)
if S.onCrew then S.onCrew(p,0,"Released")end
return say(w,name(p).." left your crew.")
end
function M.protected(w,i)
return w.hq==i and w.bases[i]~=nil and w.bases[i].owner==crew
end
function M.homeWait(w)
if w.options and w.options.sbHome then return nil end
local minutes=math.ceil(((w.homeMoveAt or 0)-w.world)/60)
if minutes>0 then return string.format("%dh %02dm",math.floor(minutes/60),minutes%60)end
return nil
end
function M.homeBlock(w,i)
local b=w.bases[i]
if not b or b.owner~=crew or C.sites[i].retired then return "Choose an owned site." end
if w.hq==i then return "Already home." end
if w.war and w.war.site==i then return "Raid in progress here." end
if w.plan and w.plan.site==i then return "A raid is scheduled here." end
if busy(w,i)or w.hq and busy(w,w.hq)then return "Wait for the handoff or raid to end." end
local wait=M.homeWait(w)
return if wait then "Home can move in "..wait.."." else nil
end
function M.home(w,i)
local why=M.homeBlock(w,i)
if why then return false,why end
w.hq=i
w.homeMoveAt=w.world+86400
return say(w,C.sites[i].label.." is now home.")
end

local function locked(w,i)
local b=w.bases[i]
if not b or b.owner~=crew then return "Choose an owned site." end
if busy(w,i)then return "Wait until the raid ends." end
if present(b.head.uid)then return "Leave the site before changing managers." end
return nil
end
function M.relief(b)
for n,p in ipairs(b.vets or{})do if p.relief then return p,n end end
return nil
end
local function relieve(w,i)
local b=w.bases[i]
local replacement,n=M.relief(b)
if n then table.remove(b.vets,n)end
S.city.track(w,i)
b.head=replacement or S.newMember(w,crew)
b.head.relief=nil
S.city.track(w,i)
if S.onPromotion then S.onPromotion(i,b.head,"Foreman")end
end
function M.defect(w,r)
local id=r.uid
if S.runs and S.runs.busy(w,id)then return nil end
if r.dead then return false end
if present(id)then return nil end
local p,from,n=M.find(w,id)
local at=if from and from>0 then from else r.leaveSite
if not C.sites[at]then at=w.hq or S.land(w,crew)[1]end
if busy(w,at)then return nil end
local base,site=w.bases[at],C.sites[at]
if base and base.owner==crew then p=p or S.roster(w,at,id)end
if p and p.fallen then return false end
local prior=(p and p.originCrew)or r.priorCrew or(site and site.owner)
local to,best,home
for i,b in ipairs(w.bases)do
if b.owner==crew or b.vacantUntil then continue end
if S.roster(w,i,id)then return false end
if b.head.due or b.tasks or busy(w,i)then continue end
local q=C.sites[i]
local d=if site then(site.x-q.x)^2+(site.y-q.y)^2 else i
local original=b.owner==prior
if not to or original and not home or original==home and d<best then
to,best,home=i,d,original
end
end
if not to then return nil end
local target=w.bases[to]
local full=target.vets and#target.vets>=8
if full and w.displaced and#w.displaced>=18 then return nil end
if not p then
p=S.identity(w,crew,id,nil,nil,nil,r.name)
p.trait=r.leaveTrait or p.trait
elseif n then table.remove(w.crew,n)
elseif base.head.uid==id then relieve(w,at)
else S.replace(w,at,id)end
if p.originCrew=="Civilian" then p.recruited=true end
p.guardReturn,p.guardStance=nil,nil
p.originCrew,p.trust,p.trustProgress,p.relief=nil,nil,nil,nil
p.look,p.grudge,p.hurtAt=r.leaveModel or p.look,math.max(1,p.grudge),w.t
if full then p=S.displace(w,at,p,target.owner)else S.contact(w,to,p)end
S.say(w,"Crew",name(p).." defected to "..C.groups[target.owner].label..".")
return p,to
end
function M.postBlock(w,id,from,i)
if S.runs and S.runs.busy(w,id)then return "On a delivery. Wait for the courier to return." end
if from==i then return "Already managing this site." end
if S.guard and S.guard.active(id)==id then return "Dismiss this bodyguard first." end
return locked(w,i)or(from>0 and locked(w,from))
or(present(id)and "Let this person leave the scene first.")
end
function M.assign(w,id,i)
local p,from,n=M.find(w,id)
if not p then return false,"Select a recruit." end
local why=M.postBlock(w,id,from,i)
if why then return false,why end
p.guardReturn,p.guardStance=nil,nil
if from>0 then relieve(w,from)else table.remove(w.crew,n)end
local b=w.bases[i]
local prior=b.head
S.city.track(w,i)
b.head=p
S.city.track(w,i)
if prior.originCrew then
if not prior.fallen then reserve(w,prior,"Reserve")end
elseif not prior.due then
for _,q in ipairs(b.vets or{})do q.relief=nil end
prior.relief=true
S.contact(w,i,prior)
end
if S.onCrew then S.onCrew(p,i,"Manager")end
return say(w,name(p).." now runs "..C.sites[i].label..".")
end
function M.recall(w,i)
local why=locked(w,i)
if why then return false,why end
local p=manager(w.bases[i])
if not p then return false,"No manager assigned." end
relieve(w,i)
reserve(w,p,"Reserve")
return say(w,name(p).." returned to reserve.")
end
function M.lost(w,i)
if w.hq==i then w.hq=nil w.homeMoveAt=nil end
local p=manager(w.bases[i])
if p then reserve(w,p,"Reserve")end
end
function M.dead(w,id)
local p,_,n=M.find(w,id)
if p then
p.fallen=true
p.guardReturn,p.guardStance=nil,nil
if n then table.remove(w.crew,n)end
end
end

function M.guardHealth(p)
local base=if p.trait=="Loyal" then 3 else 2
return base+(math.clamp(p.trust or 1,1,5)-1)*.25
end
function M.guardAim(p,w,normal)
if not normal and w and w.options and w.options.sbAim then return 100 end
local base=if p.trait=="Bold" then 100 else 60+7*(math.clamp(p.trust or 1,1,5)-1)
return upgrade.aim(w,base)
end
function M.role(p)
local level=(p.trust or 1)-1
if p.trait=="Resourceful" then
return p.trait,15+level,level
elseif p.trait=="Cautious" or p.trait=="Loyal" then
return p.trait,10+level,4+level
end
return p.trait,5+level,8+level
end
function M.personal(w,p,defending)
if not p or p.due then return 0 end
local n=math.min(4,p.wins or 0)
if p.trait=="Bold" then n+=2 end
if defending and p.trait=="Loyal" then n+=4 end
if p.hurtAt and not p.lastWin and w.t-p.hurtAt<300 then n-=4 end
return n
end
function M.multiplier(w)return if w.options and w.options.sbIncome then 2 else 1 end
function M.output(w,i,p)
local extra,points=0,0
if p and p.originCrew and not p.fallen then
local _,money,defense=M.role(p)
extra,points=money,defense
end
return(C.sites[i].rate+extra)*M.multiplier(w),points+(if M.protected(w,i)then 4 else 0)
end
function M.rate(w,i)
local rate=M.output(w,i,manager(w.bases[i]))
return rate
end
function M.budget(w,preview)
local idle=#(w.crew or{})+(if preview then 1 else 0)
local count,gross=idle,0
for i,b in ipairs(w.bases)do
if b.owner~=crew or C.sites[i].retired then continue end
if manager(b)then count+=1 end
if not b.vacantUntil and not b.tasks then gross+=M.rate(w,i)end
end
local wages=count*cycleWage(w)
local net=math.max(0,gross-wages)
local fees=(w.signingFees or 0)+(if preview then signing else 0)
return{gross=gross,count=count,reserves=idle,wages=wages,net=net,fees=fees,
next=math.max(0,net-fees),wage=cycleWage(w),signing=signing}
end
function M.takeHome(w,gross,period,cycles,wages)
if gross<=0 then return 0 end
local rate=gross/cycles
local fresh=if w.wagePeriod then math.clamp(period-w.wagePeriod,0,cycles)else cycles
local net=rate*(cycles-fresh)
if fresh<cycles and period>=w.wagePeriod then
local left=w.wageLeft or 0
net-=math.min(rate,left)
w.wageLeft=if left>rate then left-rate else nil
end
if fresh>0 then
local cost=wages or M.budget(w).wages
net+=math.max(0,rate-cost)*fresh
w.wageLeft=if cost>rate then cost-rate else nil
w.wagePeriod=period
end
local fees=w.signingFees or 0
w.signingFees=if fees>net then fees-net else nil
return math.max(0,net-fees),gross-net
end
function M.defense(w,i)
local b=w.bases[i]
if b.owner~=crew then return 0 end
local _,points=M.output(w,i,manager(b))
return points
end
function M.trustStep(w,i)
return(if w.hq==i then 2 else 1)*(if w.options and w.options.sbTrust then 4 else 1)
end
function M.paid(w,i,elapsed)
local p=manager(w.bases[i])
if not p then return end
local progress=(p.trustProgress or 0)+elapsed*M.trustStep(w,i)
p.trust=math.min(5,p.trust+math.floor(progress/4))
p.trustProgress=if p.trust<5 and progress%4>0 then progress%4 else nil
if p.trust>=3 and not p.nickname and S.trusted then S.trusted(p)end
end
function M.accrue(w,i,first,elapsed,changes)
local p=manager(w.bases[i])
local amount=0
for phase=1,5 do
local span=elapsed
if phase<5 and p and p.trust<5 then
local step=M.trustStep(w,i)
span=math.clamp(math.ceil((4-(p.trustProgress or 0))/step),1,elapsed)
end
local rate=M.rate(w,i)
changes[first]=(changes[first]or 0)+rate
first+=span
changes[first]=(changes[first]or 0)-rate
amount+=rate*span
M.paid(w,i,span)
elapsed-=span
if elapsed<=0 then break end
end
return amount
end
function M.settle(w,changes)
local dates={}
for period in pairs(changes)do table.insert(dates,period)end
table.sort(dates)
local rate,net,withheld=0,0,0
local wages=M.budget(w).wages
for k=1,#dates-1 do
local date,after=dates[k],dates[k+1]
rate+=changes[date]
local cycles=after-date
if rate>0 then
local take,paid=M.takeHome(w,rate*cycles,after-1,cycles,wages)
net+=take withheld+=paid
end
end
if withheld>0 then pocket.payroll(w,M.list,withheld)end
return net
end
return M
end
end)()

local function classicModel(components,Team)

local ClassicModel=(function()
local function upgrades(v,t,w,S,C)
local M,group=S.crew,C.groups[C.player]
local a={name=group.label,crest=group.crest,tint=group.tint,tab=7,cursor=t.cursor,
count=#M.list(w).." / "..M.capacity(w),home=w.hq and C.sites[w.hq].label,
wait=M.homeWait(w),rows={},upgrades={},n=3,at=t.upgradeAt or 1,
msg=t.msg,good=t.good and not t.upgradeConfirm,confirm=t.upgradeConfirm}
v.team=a
for n=1,3 do
local q=M.upgrades.quote(w,C,n)
local item=q.item or q.track[q.level]
q.hint=if item.slots then "Crew capacity   /   "..item.slots.." hires."
elseif item.accuracy then "Minimum accuracy   /   "..item.accuracy.." for deployed fighters."
else "Crew issue   /   "..M.arms[item.arm].label.."   /   "..item.protection.."% damage reduction for deployed fighters."
a.upgrades[n]=q
end
local q=a.upgrades[a.at]
a.hint=q.hint
v.nav="Upgrade"
v.primary=if a.confirm then "Confirm" elseif q.item then "Review" else nil
v.back=if a.confirm then "Cancel" else "Crew"
end

local function issuedGear(v,a,pick,w,M)
local issued=M.upgrades.issued(w,M).label
for k,row in ipairs(a.rows)do
local choice=pick.rows[(a.first or 1)+k-1]
if choice.kit then
if choice.pick==1 then row.choice="Crew issue"
elseif M.upgrades.included(w,choice.pick)then
row.choice=issued.."   /   Included"
local quote=a.style.quote
if quote then quote.price=0 quote.buy=0 end
end
elseif choice.key=="arm" then
if choice.pick==1 then row.note="Crew issue   /   "..issued
elseif M.upgrades.included(w,choice.pick)then
row.tag="Included"
if row.active then
v.primary=nil
a.hint="Your crew already issues the "..issued..". Choose Crew issue to use it."
end
end
end
end
end

local function team(v,t,w,S,C,rt,journal)
local pick=t.preview or t
if t.cursor==8 or pick.tab==8 then
local runs=S.runs.panel(w,pick.runs or{},rt)
v.team={tab=8,cursor=t.cursor,runs=runs,at=math.clamp(pick.at or 1,1,#runs.rows),
msg=t.msg,good=t.good,rows={},n=#runs.rows}
v.nav="Run" v.primary="Select" v.back="Crew"
return
end
if t.cursor==7 or pick.tab==7 then
upgrades(v,t,w,S,C)
return
end
Team.view(v,t,w,S,C,journal)
local a=v.team
if(a.posting or a.style)and(w.crewGear or 0)>0 then issuedGear(v,a,pick,w,S.crew)end
if a.tab==5 then
components.funds.view(v,t,w,S,C,rt)
elseif not t.cursor and not v.tabs and not a.posting and(a.tab==1 or a.tab==2)then
a.pick=t.pick or{}
for i,row in ipairs(a.rows)do
local member=pick.rows[a.first+i-1]
if member then row.mark=table.find(a.pick,member.id)end
end
end
if v.back=="Wall" then v.back=if t.pick then "Clear marks" else "Tabs" end
end

local function peopleView(v,ui)
v.tab=5
if v.inspect then return end
v.filter=v.filter or 1
v.filterFrom=ui.filterFrom
if ui.newsLink then
v.linkedHeadline=v.linkedHeadline or "News"
v.first,v.total,v.selected=1,#v.people,1
return
end
if ui.filterCursor then
v.filterCursor=ui.filterCursor
v.back="Cancel" v.nav="Category" v.primary="Results"
elseif ui.findCol then
v.back=if ui.pick then "Cancel" else "Results"
v.nav=if ui.pick then "Choose" elseif v.find.enabled then "Field" else "Category / Results"
v.primary=if ui.pick then "Apply" else "Choose"
else
local p=v.people[v.selected]
v.primary=nil
if p and not v.find.loading and(p.owner~="Animal" or Figure.supports(Figure.subject(p))or(p.report and p.report.pose))then
local frames=p.report and p.report.frames
v.primary=if frames and#frames>1 then "Hit history" else "Inspect"
v.nav=v.foot
end
end
end

return function(ui,w,S,C,rt,journal,padInput,deps)
local v=deps.buildRegion()
if not ui.open or not w or not rt.ready or rt.blocked or ui.talk then return v end
v.wall=nil v.pointer=nil
if not ui.tabs and(v.back=="Wall" or v.back=="Close")then v.back="Tabs" end
if v.tab==1 then
if v.pane=="list" and not ui.pane then v.pane="text" end
return v
elseif v.tab==5 or ui.newsLink then
peopleView(v,ui)
return v
elseif v.tab==6 then
if v.linkedStory and v.earlier then
v.hint="Left / Right   Choose action"
end
return v
elseif v.tab==7 then
if v.settings and not ui.features and not ui.sandbox then
v.settings[1]={"Gameplay","Open","Choose which Perpetuity features are active in this campaign."}
end
return v
end

local CREW,cfg=deps.CREW,deps.cfg
local timeLeft,distance,range=deps.timeLeft,deps.distance,deps.range
local people,map=deps.people,deps.map
local j,a,cl=w.job,w.war,w.claim
local function dist(i)return range(distance(rt.x,rt.y,rt.z,C.sites[i]))end
if ui.raidOrder then
components.orders.view(v,ui.raidOrder,w,S,C,rt,dist)
elseif v.tab==4 and not ui.fam then
local operations=deps.operations
local prior=operations[ui.ops]
deps.groupSites()
local pos=if prior then table.find(operations,prior)else ui.ops
ui.ops=math.clamp(pos or 1,1,math.max(1,#operations))
local selected=operations[ui.ops]
v.sites=C.sites v.known=deps.known v.owners=deps.owners
if rt.x and rt.y then
v.mapPlayer={x=rt.x,y=rt.y}
if w.options.mapFog~=false then v.fog=rt.fog end
end
if not selected or prior and not pos then
ui.team=nil ui.siteAction=nil ui.timeline=nil ui.routeWarning=nil
if not ui.tabs then ui.atlas="owners" end
end
if ui.team then
if selected and ui.team.manage==selected and w.bases[selected].owner==CREW then
team(v,ui.team,w,S,C,rt,journal)
return v
end
ui.team=nil ui.siteAction=nil
end
if selected and ui.siteAction==4 and w.bases[selected].owner=="Vacant" then ui.siteAction=nil end
if ui.tabs or ui.atlas or not selected then
v.atlas=if deps.currentAtlas then deps.currentAtlas()else S.city.overview(w,deps.known)
v.back=if ui.tabs then "Close" elseif ui.atlas=="sites" then "Owners" else "Tabs"
if not selected then
v.foot="No known sites" v.hint="Explore to discover gang sites."
end
v.primary="Choose owner"
if ui.atlas then
local a=v.atlas
if ui.atlas=="sites" then
a.selectedSite=operations[ui.ops]
ui.owner=a.owners[a.selectedSite]
v.primary="Browse sites"
else
if ui.owner=="Vacant" and a.counts.Vacant==0 then ui.owner=CREW end
v.primary=if ui.owner=="Vacant" then "Browse sites" else "Open family"
end
a.selectedOwner=ui.owner
end
return v
end
v.back="Map"
if cl then
local site=C.sites[cl.site]
local left=math.max(0,math.ceil(cfg.exitRange-distance(rt.x,rt.y,rt.z,site)))
v.progress=S.progress(cl,w)
v.exit=site.label.."   /   "..(if cl.tasks then "Finish site objectives ("..cl.tasks..")" else "Move "..left.." m farther away")
end
local rows=if cl then 7 else 8
local first=math.clamp(ui.ops-3,1,math.max(1,#operations-rows+1))
v.ops={}v.first=first v.total=#operations v.selected=ui.ops-first+1
v.nav="Operation" v.primary="Actions"
local b=w.bases[selected]
local seek=b.owner~="Vacant" and not b.head.due and not S.located(w,selected)
local tracking=if seek then(if w.seek==b.head.uid then "Stop looking" else "Seek lead")
elseif rt.pin==selected then "Clear pin" else "Pin site"
v.mapCommands={"GPS site","Site history",tracking,
if b.owner==CREW then "Assign Crew" elseif b.owner~="Vacant" then "Order raid" else nil}
v.siteAction=ui.siteAction
if ui.siteAction then
v.nav="Action" v.primary="Select" v.back="List"
if ui.siteAction==2 then
local old=S.city.timeline(w,selected)[2]
if old and seek and old.uid==b.head.uid then v.hint="Previous   /   Officer unidentified"
else v.hint=if old then "Previous   /   "..(S.displayName(old)or old.label)else "No earlier leaders recorded." end
elseif ui.siteAction==3 then
v.hint=if seek and w.seek==b.head.uid then "Stop asking about this officer."
elseif seek then "Ask members of this family about the officer at this site."
elseif rt.pin==selected then "Remove this site's pin."
else "Keep this site marked on the game map."
elseif ui.siteAction==4 then v.hint=if b.owner==CREW then "Choose a manager from your roster and compare income and defense." else "Review the deployment cost before sending your crew."
end
end
if ui.timeline then
v.back="Sites"
v.primary="GPS site"
if Extended and Extended.archive then
v.timeline,v.totalPosts,ui.past=Extended.archive.site(w,selected,C,S.city.timeline,ui.past)
v.firstPost=ui.past
ui.older=math.max(0,v.totalPosts-6)
if ui.older>0 then v.nav="History" end
else v.timeline=S.city.timeline(w,selected)end
v.lastHit=S.contracts.last(w,selected)
for _,entry in ipairs(v.timeline)do
local hidden=entry.uid~=0 and entry.uid==b.head.uid and not S.located(w,selected)
entry.name=if hidden then "Officer unidentified" else S.displayName(entry)
entry.age=S.city.age(w.world-entry.at)
end
end
v.warning=ui.routeWarning
for k=first,math.min(first+rows-1,#operations)do
local i=operations[k]
table.insert(v.ops,components.siteView.operation(w,C,S,map,rt,i,dist,timeLeft))
end
elseif v.tab==3 then
if ui.naming then
v.naming=ui.naming v.back="Cancel" v.primary="Select"
return v
end
if not ui.team then ui.team=Team.open(w,S,C,journal)end
ui.team.wallTime=ui.wallTime
team(v,ui.team,w,S,C,rt,journal)
if v.team.site then v.team.distance=dist(v.team.site)end
if ui.routeWarning and v.team.tab==3 and not ui.team.cursor and not ui.team.manage and not ui.tabs then
v.team.msg=ui.routeWarning v.team.good=false
end
if ui.tabs then v.back="Close"
elseif ui.team.cursor then
v.back=if ui.team.cursor==ui.team.tab and ui.team.tab>=6 then "Tabs" else "Cancel"
v.primary=if ui.team.cursor==Team.naming then "Edit name" else "Open"
end
elseif ui.fam then
local id=S.teams[ui.fam]
local f=w.families[id]
local land={}
for _,i in ipairs(S.command(w,id))do
if S.mapVisible(w,i)then table.insert(land,i)end
end
if not table.find(land,ui.branch)then ui.branch=land[1]ui.treeFocus=false end
v.kicker=string.format("FAMILY   %02d / %02d",ui.fam,#S.teams)
v.title=C.groups[id].label
local tree={id=id,crew=id==CREW,lieutenants=S.lieutenants(#land),selected=table.find(land,ui.branch or 0),posts={},pinned=rt.pin==ui.branch}
v.tree=tree
tree.canRecord=Extended and Extended.lineage and Extended.lineage.available(w)
if tree.canRecord and ui.chronicle then
tree.record=Extended.lineage.view(w,S,C,journal,id,ui.chronicle)
tree.siteCount=#land
v.kicker="FAMILY   /   HISTORY"
v.primary="Return"
end
tree.profile=C.groups[id].profile
tree.focus=ui.treeFocus
tree.crewNote=if w.hq then "Home   /   "..C.sites[w.hq].label else "No home base selected"
S.bank.summary(w,tree,if id==CREW then S.crew.budget(w)else nil)
tree.results=f.wins..(if f.wins==1 then " win" else " wins").."   /   "..f.loss..(if f.loss==1 then " loss" else " losses")
if id~=CREW then
local r=S.relation(w,id,CREW)
tree.stance=(if r<=cfg.warLine then "At war" elseif r<=cfg.clashLine then "Hostile" else "Uneasy").." ("..r..")"
end
if tree.record then return v end
for _,i in ipairs(land)do
local b=w.bases[i]
local known=b.head.due or S.located(w,i)
local sought=not known and w.seek==b.head.uid
table.insert(tree.posts,{role=S.rank(w,i),name=S.displayName(b.head),due=b.head.due,unknown=not known,sought=sought,
site=if known then C.sites[i].label elseif sought then "Seeking lead" else "Location unknown",
down=known and cl and cl.site==i,job=known and j and j.site==i,war=known and a and a.site==i,planned=known and w.plan and w.plan.site==i})
end
components.siteView.familySites(v,ui,w,S,C,rt,map,land,dist,timeLeft)
if tree.selected then
local officer=w.bases[ui.branch].head
if officer.due then
tree.trait="Leadership vacant"
tree.grudge=w.bases[ui.branch].tasks or timeLeft(officer.due)
tree.history=if w.bases[ui.branch].tasks then "Site objectives pending." else "The post will stay open until a replacement takes command."
else
v.memory=people.memory.view(officer.uid,if officer.originCrew then officer else nil)
tree.temper=officer.trait
local history=journal:detail(officer.uid)
tree.trait=officer.trait.."   /   "..officer.wins..(if officer.wins==1 then " win" else " wins")
tree.grudge=if officer.originCrew then "Trust   "..officer.trust.." / 5" else "Grudge   "..officer.grudge.." / 5"
tree.history=if officer.recruited then "Former civilian"
elseif history and history.outcome=="Dead" then "Dead"
elseif people.injury(officer.uid)then "Injured"
elseif officer.beat then "Beat you "..(if officer.beat==1 then "once" else officer.beat.." times")
elseif officer.hurtAt then "Survived your attack"
elseif officer.promoted then officer.promoted
elseif journal.index[officer.uid]then "Seen before" else "No prior contact"
if officer.rankAt then tree.history="Promotion in "..timeLeft(officer.rankAt)end
end
if not ui.treeFocus then return v end
v.nav="Officer "..tree.selected.." / "..#land
local row=tree.posts[tree.selected]
if row.unknown then
tree.pinned=false
v.primary=if row.sought then "Stop looking" else "Seek lead"
v.kicker="FAMILIES   /   CHAIN OF COMMAND"
else
v.primary=if tree.pinned then "Clear pin" else "Pin site"
v.kicker=if tree.pinned then "PINNED   /   "..row.site else "FAMILIES   /   CHAIN OF COMMAND"
end
end
end
return v
end
end)()

return ClassicModel
end

return{classicModel=classicModel,siteView=SiteView,pointer=Pointer,wallOptions=WallOptions,yard=Yard,paintMap=PaintMap,broadcast=Broadcast,parking=DriveBy.parking,modules=modules,optics=Optics,economy=Economy,familyView=FamilyView,world=World,venues=Venues,districts=Districts,tips=Tips,encounters=Encounters,ownership=Ownership,notices=Notices,figure=Figure,journal=Journal,given=GivenNames,bodyguard=Bodyguard,crewName=CrewName,crew=Crew}
