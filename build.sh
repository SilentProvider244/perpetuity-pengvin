#!/usr/bin/env bash
# Builds Perpetuity for PengVIn into dist/ and refreshes scripts/ and licenses/: the original scripts from upstream/ with the changes below, plus the Linux library.
# Needs bash, python3, node, a C++20 compiler and Rust.
set -euo pipefail
W=$(cd "$(dirname "$0")" && pwd); B=$W/build; D=$W/dist/perpetuity
rm -rf "$B" "$W/dist"; mkdir -p "$B" "$D/scripts"; cp -a "$W/upstream/source" "$B/source"; rm -rf "$B/source/release"
S=$B/source/src
replace() { # file old new: exactly one match, or stop
  python3 -I - "$S/$1" "$2" "$3" <<'P'
import sys
p,a,n=sys.argv[1:]; t=open(p,encoding='utf-8',newline='').read(); assert t.count(a)==1,(p,a,t.count(a))
open(p,'w',encoding='utf-8',newline='').write(t.replace(a,n))
P
}
# F3 is PengVIn's FPS display
# Tab and LB+RB belong to other mods (weapon wheel and flight in VIronMan): 0 and Y switch the layout.
replace interfacemode.luau 'if pad.key==9 then "F2" else 9' 'if pad.key==48 then "F2" else 48'
replace interfacemode.luau '        local lb,rb=pad.pressed("LB"),pad.pressed("RB")
        local together=(lb or pad.down("LB")) and (rb or pad.down("RB"))
        local hit=(lb or rb) and together and not m.chord
' '        local lift=pad.pressed("Y")
        local hit=lift and not m.chord
'
replace interfacemode.luau 'm.key,m.chord=held,together' 'm.key,m.chord=held,lift or pad.down("Y")'
replace interfacemode.luau '(pad.labels().tabs:gsub("%s*/%s*","+")) elseif pad.key==9 then "F2" else "Tab"' 'pad.labels().switch elseif pad.key==48 then "F2" else "0"'
replace controller.luau 'ask="X",stick="RS"}' 'ask="X",switch="Y",stick="RS"}'
replace controller.luau 'ask="Square",stick="R3"}' 'ask="Square",switch="Triangle",stick="R3"}'
replace controller.luau 'ask="Y",stick="RS"}' 'ask="Y",switch="X",stick="RS"}'
replace controller.luau 'tabs="L1/R1",stick="R3"}' 'tabs="L1/R1",switch="Y/Triangle",stick="R3"}'
replace runtime.luau '"Q","E",9,"F2"}' '"Q","E",9,48,"F2"}'
replace config.luau 'key = "F3"' 'key = "F1"'
replace people.luau 'or "F3"' 'or "F1"'
replace runtime.luau 'Waiting for a Story tag. Check your VISE version and storage.' 'Waiting for a story slot. Load a Story Mode save.'
# The campaign stays in VISE's script storage, where every save of this port keeps it: the original moved it into a database its Windows plugin writes.
replace runtime.luau '    if nativeHost or testBridge then
' '    if testBridge then
'
# PengVIn tells the script which save is loaded. Nothing is written into the save itself.
replace campaigntags.luau '        return gen,tag
' '        return gen
'
replace campaigntags.luau '        if err or (tag~=nil and not valid(tag)) then return gen,nil,"Unreadable Story tag. Reload this save before continuing." end
' ''
replace campaigntags.luau '        return api and type(api.save_set)=="function" and store and type(store.set)=="function"
' '        return false
'
# The "Pay earnings into BuckMe" and panel switches of the mod settings
replace runtime.luau '        events.on("inperpetuity.bank.ready",function(msg)' '        events.on("inperpetuity.settings",function(r)
            if type(r)=="table" and type(r.bank)=="boolean" then cfg.bank=r.bank cfg.fade=r.fade end
        end)
        events.on("inperpetuity.bank.ready",function(msg)'
# The base panel hides after 8 seconds and returns when something changes
replace siteview.luau 'function M.card(w,rt,C,S,cfg,d,timeLeft)' 'local fullCard
function M.card(w,rt,C,S,cfg,d,timeLeft)
    local info=fullCard(w,rt,C,S,cfg,d,timeLeft)
    local s=rt.scene
    if not info or not cfg.fade or info.attackers or (w.claim and w.claim.site==s.i) then return info end
    local key=tostring(info.action)..tostring(info.status)..tostring(info.remaining)
    if s.cardKey~=key then s.cardKey=key s.cardTill=w.t+8 end
    return if w.t<s.cardTill then info else nil
end
function fullCard(w,rt,C,S,cfg,d,timeLeft)'
# After 45 seconds with only the game's own workers at a base, one of them leads it (it could not be taken otherwise)
replace runtime.luau '                if a.staff or a.arrived or (s.owner==CREW' '                if a.staff and w.t-s.since<45 or a.arrived or (s.owner==CREW'
replace runtime.luau '            choice.role="head"
' '            choice.role="head"
            if choice.staff then log("Worker leads / "..s.center.label) end
'
# Defenders left: also people of the owner who fight the player but have no entry in the campaign
replace siteview.luau '        info.remaining=total-n
' '        -- Nobody joins the count once the leader is down.
        s.closed=true
        info.remaining=total-n+(if s.others then s.others() else 0)
'
replace siteview.luau '        guards[uid]=true
        standing+=1
    end
' '        guards[uid]=true
        standing+=1
    end
    standing+=if s.others then s.others() else 0
'
replace localspawns.luau '        function s.probePosts()
' '        local bind,fighters=s.bind,{}
        function s.bind(h,model,x,y,z)
            local row=bind(h,model,x,y,z)
            if not row and s.owner~=C.player and not s.battle and not s.closed and z and not fighters[h] and not s.roster[h] and not Species[model]
                and (x-center.x)^2+(y-center.y)^2<=85^2 and math.abs(z-center.z)<=15 and dead(h)==false
                and call("PED::IS_PED_HUMAN","h->b",h)==true and call("PED::IS_PED_A_PLAYER","h->b",h)==false
                and call("PED::_IS_PED_A_COP","h->b",h)==false and call("PED::IS_PED_IN_COMBAT","h,h->b",h,rt.me)==true then
                -- Only people of this owner and hired guards. Police and bystanders never count.
                local id=call(current,"h->u32",h)
                if belongs(id,s.owner) or id==0xB85C6736 or id==0xB94FC338 then fighters[h]={model=model} end
            end
            return row
        end
        -- People who fight the player here but hold no place in the campaign.
        function s.others()
            local n=0
            for h,row in pairs(fighters) do
                if s.roster[h] or not same(h,row) or dead(h)~=false or call("PED::IS_PED_INCAPACITATED","h->b",h)==true then fighters[h]=nil
                else n+=1 end
            end
            return n
        end
        function s.probePosts()
'
# "Nearby or tracked", a third choice for Options > Operation icons: icons leave the minimap beyond about 150 m unless tracked or picked as waypoint.
# 0x52521B55 is blip_modifier_short_range. The icons use a plain mission style then: the objective style also draws a dot in the world at any distance.
# End-of-line comments go first, the content module is close to the 256 KiB limit.
python3 -I - "$S"/{markers,runtime,controlpass,controller,optics}.luau <<'P'
import re,sys
for p in sys.argv[1:]:
    t=open(p,encoding='utf-8',newline='').read()
    t=re.sub(r'(?m)^([^\n"\x27\[]*\S)[ \t]+-- (?!.*vise-validate)[^\n]*$',r'\1',t)
    open(p,'w',encoding='utf-8',newline='').write(t)
P
python3 -I - "$S/huntparty.luau" <<'P'
import re,sys
p=sys.argv[1]; t=open(p,encoding='utf-8',newline='').read()
t,n=re.subn(r', -- \w+ +(-- vise-validate: model-hash)',r', \1',t); assert n>=8,n
open(p,'w',encoding='utf-8',newline='').write(t)
P
replace markers.luau '    local delivery,retryLoad
' ''
replace markers.luau '    local function stockParent(id)
' '    local near=false
    local delivery,retryLoad
    local function stockParent(id)
'
replace markers.luau '        if id=="Aid" or id=="Encounter" then return objective end
        return if crests[id] and id~="Planned" and id~="War" then property else objective
' '        return if id~="Aid" and id~="Encounter" and crests[id] and id~="Planned" and id~="War" then property elseif near then (if id=="War" or id=="Planned" or id=="Target" then 0x63B83205 else property) else objective
'
replace markers.luau '    function m.update(w,pin,x,y,actor,tx,ty,tz,focus)
' '    local function restyle()
        near=not near
        for _,r in pairs(funerals) do remove(r) end
        table.clear(funerals)
        m.approach() m.encounter(nil,nil) clearEscort(1) clearEscort(2) m.clearLeader() m.resetSites() showZone(nil) radius(0)
        remove(contract) contract=nil
        remove(waiting) waiting=nil offerAt=nil
        remove(delivery) delivery=nil retryLoad=nil
        for _,h in pairs(styles) do if h then pcall(api.style_remove,h) end end
        table.clear(styles)
    end
    local function quiet(w)
        if not near or w.t<(m.q or 0) then return end
        m.q=w.t+.25
        local a,b
        if query("MAP::IS_WAYPOINT_ACTIVE","->b") then a,b=vise.native.call("MAP::_GET_WAYPOINT_COORDS","->v3") end
        local function set(r,keep)
            if not r or not r.id then return end
            local far=not keep and r~=sites[tracked or 0] and not (watch and watch.row==r) and not (a and r.x and (r.x-a)^2+(r.y-b)^2<3600)
            if far~=(r.q==true) then r.q=far query("MAP::BLIP_"..(if far then "ADD" else "REMOVE").."_MODIFIER","i32,u32->b",r.id,0x52521B55) end
        end
        set(contract) set(live) set(mystery) set(escorts[1]) set(escorts[2]) set(delivery) set(waiting)
        for _,r in pairs(funerals) do set(r) end
        for i,r in pairs(sites) do
            if r.kind and r.kind~="Operation" and r.kind~="Intel" and stockParent(r.kind)~=property then set(r,r.kind=="War" and w.bases[i].owner==C.player) end
        end
    end
    function m.update(w,pin,x,y,actor,tx,ty,tz,focus)
        if (w.options.near==true)~=near then restyle() end
'
# The game also draws a dot in the world for a search area or war zone, at any distance. "Nearby or tracked" shows the circle only within 150 m of its edge and only on the pause map (0xB170E8AF is blip_modifier_pause_map_only); the icon stays there at any distance.
replace markers.luau '    local function showZone(w)
        local battle=w and w.war and w.war.site
' '    local px,py
    local function far(p,r) return near and px and (p.x-px)^2+(p.y-py)^2>(r+150)^2 end
    local function ring(p,r,c)
        local id=tracker:add_radius_blip(p.x,p.y,p.z,r,{style=0x4A60B7C0,color=c})
        if id and near then query("MAP::BLIP_ADD_MODIFIER","i32,u32->b",id,0xB170E8AF) end
        return id
    end
    local function showZone(w)
        local battle=w and w.war and w.war.site
        if battle and far(C.sites[battle],cfg.radius) then battle=nil end
'
replace markers.luau 'id=tracker:add_radius_blip(p.x,p.y,p.z,cfg.radius,{style=0x4A60B7C0,color=Nav.COLORS.RED})' 'id=ring(p,cfg.radius,Nav.COLORS.RED)'
replace markers.luau 'id=tracker:add_radius_blip(x,y,z,r,{style=0x4A60B7C0,color=Nav.COLORS.YELLOW})' 'id=ring(p,r,Nav.COLORS.YELLOW)'
replace markers.luau 'Custom plates unavailable. Using stock symbols for tracked sites.' 'Custom plates unavailable.'
replace markers.luau 'Map declined the turf war radius. Keeping the site icon.' 'No war radius on the map.'
replace markers.luau 'Map declined the search radius. Keeping the search pin.' 'No search radius on the map.'
replace markers.luau '        local a=searchArea
' '        local p={x=x,y=y,z=z}
        if r and far(p,r) then r=nil end
        local a=searchArea
'
replace markers.luau '        if (w.options.near==true)~=near then restyle() end
' '        if (w.options.near==true)~=near then restyle() end
        px,py=x,y
'
replace markers.luau '        tracker:tick()
        checkRoute(w.t,x,y)
' '        tracker:tick()
        checkRoute(w.t,x,y)
        pcall(quiet,w)
'
replace options.luau '    w.options.easy=o.easy==true
' '    w.options.easy=o.easy==true
    w.options.near=o.near==true
'
replace options.luau 'if k==2 then o.sites=not o.sites' 'if k==2 then o.near,o.sites=o.sites and not o.near,not o.near'
replace options.luau '{"Operation icons",if o.sites then' '{"Operation icons",if o.near then "Nearby or tracked" elseif o.sites then'
replace options.luau '"Controls site icons on GTA'"'"'s map and radar. Tracked sites and known disputes stay visible."' '"Nearby or tracked keeps icons over 150 m away off the minimap, except attacks on your own bases. The pause map keeps them all."'
# The update check asks the Windows plugin and its installer. Here updates come through PengVIn's mod list.
# Options > Language also offers German and Portuguese and is the same setting as in PengVIn's mod settings.
python3 -I - "$S/options.luau" "$S/display.luau" "$S/walloptions.luau" <<'P'
import sys
p,d,o=sys.argv[1:]; t=open(p,encoding='utf-8',newline='').read()
def r(x,y,n=1):
    global t
    assert t.count(x)==n,(x,t.count(x)); t=t.replace(x,y)
a=t.index('-- A check belongs to the running script'); b=t.index('-- Ask once when a new campaign has no saved preference')
t=t[:a]+"""function M.updates()
    local function none() end
    return {state="PengVIn",hint="Updates for this version come through PengVIn's mod list. Nothing is checked from here.",check=none,refresh=none}
end
M.languages=languages
"""+t[b:]
r('local languages={"en","fr","es"}','local languages={"en","de","fr","es","pt"}')
r('local titles={en="English",fr="Français",es="Español"}','local titles={en="English",de="Deutsch",fr="Français",es="Español",pt="Português (Brasil)"}')
r('{titles.en,titles.fr,titles.es}','{titles.en,titles.de,titles.fr,titles.es,titles.pt}')
r("This preference follows your campaign.","It is the same setting as in PengVIn's mod settings.")
r('        v.update=u\n        v.primary=if u.waiting then nil elseif u.state=="Not checked" then "Check" else "Check again"','        v.primary=nil')
# The setting in PengVIn counts; the campaign only keeps a copy of it.
r('w.options.language=if titles[o.language] then o.language else initialLanguage(host)','w.options.language=languages[C.tongue or 0] or (if titles[o.language] then o.language else initialLanguage(host))')
r('elseif k==languageRow and ui.localize then ui.localize(w.options.language) end','elseif k==languageRow and ui.localize then ui.localize(w.options.language) if ui.tell then ui.tell(table.find(languages,w.options.language)) end end')
open(p,'w',encoding='utf-8',newline='').write(t)
t=open(d,encoding='utf-8',newline='').read()
r('ipairs({"English","Français","Español"})','ipairs({"English","Deutsch","Français","Español","Português (Brasil)"})')
open(d,'w',encoding='utf-8',newline='').write(t)
t=open(o,encoding='utf-8',newline='').read()
r('item[2]=="Known sites" or','item[2]=="Known sites" or item[2]=="Nearby or tracked" or')
open(o,'w',encoding='utf-8',newline='').write(t)
P
# Say in the game when VISE's script storage is nearly full (64 KiB unless vise.ini allows more), before the campaign stops saving
replace notices.luau 'function N.tick(vise,w,rt,ui,notify)
' 'function N.tick(vise,w,rt,ui,notify)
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
'
# Cards always sit above the game's own phone messages in the bottom right corner
replace display.luau 'local bottom=if v.contact or v.ask or v.follow then 242 else 36' 'local bottom=242'
# The first registration makes VISE patch the game (about 110 ms): do it behind the black loading screen
replace runtime.luau '    local function enableFilter()
        if filterToken or w.t<(rt.nextHook or 0) then return end
        rt.nextHook=w.t+15' '    local function enableFilter(early)
        if filterToken or (not early and w.t<(rt.nextHook or 0)) then return end
        if not early then rt.nextHook=w.t+15 end'
replace runtime.luau '        if not rt.warnedSpawn then' '        if not early and not rt.warnedSpawn then'
replace runtime.luau '            services.waitFor(rt,log,reason)
            if rt.ready then stop() end
            return' '            services.waitFor(rt,log,reason)
            if rt.ready then stop() end
            if not rt.early and reason=="screen faded out" then rt.early=true enableFilter(true) end
            return'
# A fight whose last fighters cannot reach each other never ended: 60 s after the deadline without a casualty it is settled, for the attackers only if no defender is left standing
replace runtime.luau '            if result~=nil then
                if a.playerClaim' '            local tally=a.lost+a.defeated
            if s.tally~=tally or w.t<a.ends or #rt.actors~=sampled or s.wave and s.wave:pending_count()>0 then s.tally,s.still=tally,w.t end
            if result==nil and a.wave and w.t-s.still>=60 then result=raider~=nil and not front end
            if result~=nil then
                if a.playerClaim'
# One playthrough lies in several save files (autosave, saves made by hand): the campaign follows into the one written last
replace runtime.luau '        events.on("inperpetuity.bank.ready",function(msg)' '        events.on("inperpetuity.slots.saved",function(r)
            if slot and type(r)=="table" and r.generation==loadNumber and type(r.slot)=="string" and r.slot:match("^SARC%d%d%d%d$") then rt.follow=r end
        end)
        events.on("inperpetuity.bank.ready",function(msg)'
replace runtime.luau '        if slot then return true end
        if tag then detected=tag end
        retry-=dt' '        if slot then
            local told=rt.follow
            local to=told and told.slot
            if to==slot then
                rt.follow=nil
                pcall(events.emit,"inperpetuity.slots.followed",{generation=loadNumber,load=told.load,slot=to})
            elseif to and w and journal and not journal.loading and not rt.blocked and not rt.awaiting and w.t>=(told.after or 0) then
                rt.follow=nil
                -- Shared or linked campaigns already belong to several saves: they stay where the player put them.
                local from,old,ledgers=slot,storage,w.slotLedgers
                local new=if old.alone() then Progress.open(vise,to,cfg.saveKey,log,validateSource) else nil
                if not new or not new.alone() then return true end
                slot,detected,storage=to,to,new
                w.slotLedgers=nil
                new.budget.ready=old.budget.ready
                local function books(s)
                    journal.storage,ui.progress=s,s
                    for _,page in pairs(ui.canvas and ui.canvas.states or {}) do page.progress=s end
                end
                books(new) ui.setting=nil
                journal.dirty=true journal.reportsDirty=true rt.newsWritten=false
                if save() then
                    pcall(events.emit,"inperpetuity.slots.followed",{generation=loadNumber,load=told.load,slot=to})
                    log("Campaign follows the save / "..from.." -> "..to)
                else
                    slot,detected,storage=from,from,old
                    w.slotLedgers=ledgers
                    books(old)
                    if not told.after then log("Campaign could not follow the save to "..to..". Trying again.") end
                    told.after=w.t+10
                    rt.follow=told
                end
            end
            return true
        end
        retry-=dt'
replace progress.luau '    function p.snapshot(w,pack)' '    -- True while exactly this save plays this campaign.
    function p.alone()
        if owner~=slot or target(index,slot)~=slot then return false end
        for _,to in pairs(index.links) do if to==slot then return false end end
        return true
    end
    function p.snapshot(w,pack)'
replace runtime.luau '            slot,detected,loadNumber,retry,wait=nil,nil,gen,0,0' '            slot,detected,loadNumber,retry,wait=nil,nil,gen,0,0
            rt.follow=nil'
replace runtime.luau '        slot=detected
' '        slot=detected
        rt.follow=nil
'
# Dear Diary moves older saves into other slots: the campaign it kept with the save arrives before the slot is told
replace runtime.luau 'then detected=r.slot end' 'and not rt.lost then detected=r.slot end'
replace runtime.luau '        events.on("inperpetuity.bank.ready",function(msg)' '        events.on("inperpetuity.slots.import",function(r)
            local t=if (r.n or 0)<2 then {} else rt.part
            for k,v in r.v or {} do t[if type(k)=="number" then #t+1 else k]=v end
            rt.part=t
            if not r.v then vise.storage.set(r.k,nil) rt.lost=nil
            elseif r.last and not vise.storage.set(r.k,t) then rt.lost=true log("Storage full.") end
        end)
        events.on("inperpetuity.bank.ready",function(msg)'
# VISE's new peds arrive as hidden mission entities: the crew filter refused every one and left them behind, invisible. A visible mission entity is still refused
replace localspawns.luau '                    local mission=call(missionKey,"h->b",h)
                    local player' '                    local mission=call(missionKey,"h->b",h)
                    if mission==true and call("ENTITY::IS_ENTITY_VISIBLE","h->b",h)==false then mission=false end
                    local player'
# The title books a BuckMe credit a moment after it accepts it: wait for the balance to move (up to 15 seconds) instead of calling the payment unconfirmed at once
replace services.luau '        r.amount=n r.after=after
        r.status=if n==0 then "full" else "paid"
    end
    return r
end' '        r.amount=n r.after=after
        r.status=if n==0 then "full" else "paid"
    elseif after==q.before then r.due=n end
    return r
end'
replace runtime.luau '            local r=services.deposit(quote,req,call,current)
            rt.awaiting=nil' '            local r=services.deposit(quote,req,call,current)
            if r.due and r.due>0 and r.due<=req.amount then rt.credit=r r.actor=quote.actor return end
            rt.awaiting=nil'
replace runtime.luau '        if rt.awaiting then
            if rt.answer then' '        if rt.awaiting then
            local r=rt.credit
            local now=r and rt.me==r.actor and call("VISE::_GET_BANK_BALANCE","u32->i64",0)
            if now and now>r.before then
                r.amount=r.due r.after=r.before+r.due r.status="paid" rt.answer=r
            end
            if rt.answer then'
replace runtime.luau '                rt.awaiting=nil rt.answer=nil
                if state' '                rt.awaiting=nil rt.answer=nil rt.credit=nil
                if state'
replace runtime.luau '        rt.awaiting=nil rt.answer=nil
        S.finishPayment(w)' '        rt.awaiting=nil rt.answer=nil rt.credit=nil
        S.finishPayment(w)'
replace runtime.luau '        rt.awaiting=req.id rt.answer=nil' '        rt.awaiting=req.id rt.answer=nil rt.credit=nil'
# The room left in BuckMe comes from the title, which another mod may have raised: no fixed $2,000,000 on top
replace services.luau 'math.min(room,2000000-before)' 'room'
replace sim.luau 'and r.after<=2000000 then' 'and r.after<=1e15 then'
# German and Portuguese: the texts of this port (port/lang) behind the author's own translation. French and Spanish stay with the author's catalogs.
python3 -I - "$S"/{locale,display,classicview,markers,radio,runtime}.luau <<'P'
import sys
P=dict(zip(('locale','display','classic','markers','radio','runtime'),sys.argv[1:]))
def edit(name,*pairs):
    t=open(P[name],encoding='utf-8',newline='').read()
    for x,y in pairs:
        assert t.count(x)==1,(name,x,t.count(x)); t=t.replace(x,y)
    open(P[name],'w',encoding='utf-8',newline='').write(t)
edit('locale',
('local cached=0\n','local cached=0\nlocal Lang,tongue\nlocal own={de=2,pt=5}\n'),
('function L.select(lang,C)\n','''function L.select(lang,C)
    L.own=own[lang]
    if L.own and not Lang then
        Lang=require(if type(vise)=="table" then "inperpetuity_lang" else "./inperpetuity_lang")
        Lang.keep=protected
    end
    if Lang then Lang.set(L.own or 1) end
    tongue=lang
'''),
('    L.code=code\n','    L.code=if L.own then lang..Lang.version else code\n'),
('function L.text(s)\n','''-- Once per frame. Cached layouts compare `code`: it changes until every text of theirs is found.
function L.step()
    if not L.own then return end
    if Lang.step() then L.again=true end
    L.code=tongue..Lang.version
end
-- For names that are handed to the map once: `again` asks for another round.
function L.label(s)
    local t=L.text(s)
    if L.own and Lang.wait then L.again=true end
    return t
end
function L.text(s)
    if L.own then return if protected[s] then s else Lang.text(s) end
'''))
small='''        -- A translation that is too long gets smaller letters before it is cut off.
        if Locale.own and f and not literal then
            local q=width(s,f,true)
            if q>w then f=SMALL end
        end
'''
long='''        if Locale.own and f and width(s,f,true)>w*limit*.92 then f=SMALL end
'''
wall='if wallText then lettering(math.max(math.floor(f.size*w/q),math.ceil(f.size*.7)),f.style) else face(18,true)'
walls='if wallText then lettering(math.max(math.floor(f.size*w*limit*.92/width(s,f,true)),math.ceil(f.size*.72)),f.style) else face(18)'
edit('display',
('        if not literal then s=translate(s) end\n        -- Keep','        if not literal then s=translate(s) end\n'+small.replace('SMALL',wall)+'        -- Keep'),
('        s=translate(s)\n        local n,part=1,""','        s=translate(s)\n'+long.replace('SMALL',walls)+'        local n,part=1,""'),
('    if not v.typeset then\n','    if not v.typeset or v.inkCode~=Locale.code then\n        v.inkCode=Locale.code\n'))
edit('classic',
('        if not literal then s=translate(s) end\n        -- Keep','        if not literal then s=translate(s) end\n'+small.replace('SMALL','face(18,true)').replace('Locale.own','Locale and Locale.own')+'        -- Keep'),
('        s=translate(s)\n        local n,part=1,""','        s=translate(s)\n'+long.replace('SMALL','face(18)').replace('Locale.own','Locale and Locale.own')+'        local n,part=1,""'))
edit('markers',('if Locale then Locale.text(s) else s end','if Locale then Locale.label(s) else s end'))
edit('radio',('''    es={"Nueva carta"''','''    de={"Neuer Brief","Neue Antwort","Öffne Perpetuity, um zu lesen.","Gang-News","Revierkampf","Überfall steht bevor","Vorhut","Ein Angreifer weniger bei "," sind unterwegs zu "},
    pt={"Nova carta","Nova resposta","Abra o Perpetuity para ler.","Notícias das gangues","Guerra de território","Ataque chegando","Vanguarda","Um atacante a menos em "," estão indo para "},
    es={"Nueva carta"'''))
edit('runtime',
('        ui.localize(w.options.language)\n','''        ui.tell=function(n)
            C.tongue=n
            pcall(vise.events.emit,"inperpetuity.language",{pick=n})
        end
        defaults.tell=ui.tell -- both layouts open on a fresh copy of these
        ui.localize(w.options.language)
'''),
('        if w and not rt.blocked and rt.ready then radio.sync(rt) end\n','''        if w and not rt.blocked and rt.ready then radio.sync(rt) end
        if w and modules.locale.again and map.relabel and w.t>=(rt.relabelAt or 0) then
            modules.locale.again=nil rt.relabelAt=w.t+.5
            map.relabel()
        end
'''),
('    local function renderHud()\n','    local function renderHud()\n        modules.locale.step()\n'))
P
replace runtime.luau 'cfg.bank=r.bank cfg.fade=r.fade end' 'cfg.bank=r.bank cfg.fade=r.fade
                local tongue=components.options.languages[r.language]
                if tongue and C.tongue~=r.language then
                    C.tongue=r.language
                    if w and w.options and w.options.language~=tongue and ui.localize then
                        w.options.language=tongue
                        ui.localize(tongue)
                    end
                end
            end'
# How often raids and street encounters come, and the countdown, from the mod settings
replace siteview.luau 'local fullCard
' '-- How often gang wars and street encounters come: 1 rare, 2 normal, 3 often. A shorter wait counts at once.
function M.pace(cfg,w,r)
    if r then
        cfg.warGap=({2400,1200,600})[r.raids] or 1200
        local k=({2,1,.25})[r.street] or 1
        cfg.eventGap,cfg.eventJitter,cfg.clashGap=200*k,70*k,360*k
        cfg.timer=r.timer==true
        cfg.turf=r.turf==true
    end
    if not w then return end
    w.warAt=math.min(w.warAt,w.t+cfg.warGap*1.1)
    w.encounterAt=math.min(w.encounterAt,w.t+(cfg.eventGap+cfg.eventJitter)*(cfg.streetIntervalScale or 1))
    if type(w.nextClash)=="number" then w.nextClash=math.min(w.nextClash,w.t+cfg.clashGap) end
end
-- "Street encounters near gang territory only": the gang that holds the nearest site within 500 m, or only that owner if one is given.
-- Also the name of that site and the distance to it. With far the distance has no limit.
function M.turf(w,C,x,y,owner,far)
    local best,found,label=if far then math.huge else 500^2,nil,nil
    for i,p in ipairs(C.sites) do
        local b=w.bases[i]
        if not b or p.retired or b.vacantUntil or b.owner==C.player or b.owner=="Vacant" or (owner and b.owner~=owner) then continue end
        local d=(p.x-x)^2+(p.y-y)^2
        if d<=best then best,found,label=d,b.owner,p.label end
    end
    return found,label,found and math.sqrt(best)
end
-- For the log: whose ground a place is, and how far its nearest site is away.
function M.ground(w,C,x,y,owner)
    local who,label,d=M.turf(w,C,x,y,owner,true)
    return if who then string.format("%s / %s / %.0f m",who,label,d) else "no site"
end
-- One line for the top of the screen: the fight under way, the announced one, or the wait until the next.
function M.timer(w,cfg,S,C,clock)
    local a=w.war or w.plan
    if a then
        local crew=w.bases[a.site].owner==C.player
        local left=if not w.war then S.raidWait(w,true) elseif w.t>=a.ends then "Live" else clock(a.ends-w.t)
        return (if crew then "Raid on your crew" else "Gang war").."   /   "..C.sites[a.site].label..(if left=="" then "" else "   /   "..left)
    end
    if cfg.wars and S.enabled(w,"wars") then return "Next gang war   /   "..clock(w.warAt-w.t) end
    return nil
end
local fullCard
'
# Contract parties and funerals keep their places. A random scene then belongs to the gang whose site is near.
replace runtime.luau '                and not w.claim and not (w.job and w.job.active and not w.job.hunt) and services.clearOfHunt(rt,q.x,q.y) then
' '                and not w.claim and not (w.job and w.job.active and not w.job.hunt) and services.clearOfHunt(rt,q.x,q.y)
                and (not cfg.turf or components.siteView.turf(w,C,q.x,q.y,spec.owner)) then
'
replace runtime.luau '        if nearSite and field then return end
' '        if nearSite and field then return end
        local turf=cfg.turf==true and not field and not service and components.siteView.turf(w,C,rt.x,rt.y)
        if turf==nil then
            if w.t>=w.encounterAt and w.tension>=w.fire and rt.heldAt~=w.encounterAt then
                rt.heldAt=w.encounterAt
                log("Encounter held / no gang territory within 500 m / nearest "..components.siteView.ground(w,C,rt.x,rt.y))
            end
            return
        end
'
# The place itself counts too, not only where the player stands
replace runtime.luau '        local from=spots[1]
        if not from then return end
' '        local from=spots[1]
        if not from then return end
        if turf then
            turf=components.siteView.turf(w,C,from.x,from.y)
            if not turf then return end
        end
'
replace runtime.luau '%d people / %.1f, %.1f, %.1f",e.kind,e.owner,e.name,#v.actors,x,y,z))
' '%d people / %.1f, %.1f, %.1f",e.kind,e.owner,e.name,#v.actors,x,y,z))
                if not v.e.field then log("Encounter ground / "..(if e.memorial then "funeral / " else "")..components.siteView.ground(w,C,x,y,e.owner)) end
'
replace runtime.luau '            rt.enc={h=h,peer=peer,model=r.model}
' '            rt.enc={h=h,peer=peer,model=r.model}
            log("Encounter ground / "..components.siteView.ground(w,C,x,y,r.owner))
'
replace runtime.luau 'local owner=if service then nil else Incident.streetOwner(rt,people,closest)' 'local owner=if service then nil else turf or Incident.streetOwner(rt,people,closest)'
replace runtime.luau '        w.encounterAt=math.min(w.encounterAt,w.t+S.streetDelay(cfg.eventJitter))
' '        components.siteView.pace(cfg,w)
'
replace runtime.luau '        if type(w.nextClash)=="number" then w.nextClash=math.min(w.nextClash,w.t+cfg.clashGap) end
' ''
replace runtime.luau 'cfg.bank=r.bank cfg.fade=r.fade
' 'cfg.bank=r.bank cfg.fade=r.fade
                components.siteView.pace(cfg,w,r)
                if rt.turfTold~=cfg.turf then
                    rt.turfTold=cfg.turf
                    log("Street encounters near gang territory only / "..(if cfg.turf then "on" else "off"))
                end
'
replace runtime.luau '            v.tags=rt.tags v.contact=rt.contact
            v.specialHealth=rt.specialHealth' '            v.tags=rt.tags v.contact=rt.contact
            if cfg.timer then v.timer=components.siteView.timer(w,cfg,S,C,clock) end
            v.specialHealth=rt.specialHealth'
replace display.luau 'not v.diagnostic and not v.specialHealth then return end' 'not v.diagnostic and not v.specialHealth and not v.timer then return end'
replace display.luau '        if v.tags then nameplates(v.tags) end
        return' '        if v.tags then nameplates(v.tags) end
        if v.timer then
            local s=translate(v.timer)
            tagText(s,(sw-ui.measure_text(s,small))/2,14*scale,white,small)
        end
        return'
# The game reads which kinds of blows count (1) and one blow by name (0: any); without them it hardly ever saw one
replace reactions.luau '"PED::IS_PED_PERFORMING_MELEE_ACTION","h->b",rt.me)' '"PED::IS_PED_PERFORMING_MELEE_ACTION","h,i32,i32->b",rt.me,1,0)'
# The port's own version in the menu and the log
V=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$W/mod.toml"); grep -q '^const buildVersion="0.7.5";' "$B/source/build.cjs"
replace ink.luau 'cliModule("./lib/inperpetuity_handwriting")' 'require("./inperpetuity_handwriting")'
# The brush strokes move from the main script to a library, so that every script stays below VISE's older limit of 256 KiB.
python3 - "$B/source/build.cjs" <<'PY'
import sys
f=sys.argv[1]; t=open(f,encoding='utf-8').read()
for a,b in (("section('Ink','ink')+section('Start','runtime')",r"'\nlocal Ink=Extended.ink\n'+section('Start','runtime')"),
            ("const extensionModules={","const extensionModules={Ink:'ink',"),
            (r"'\nreturn {sandbox=Sandbox,diagnostics",r"'\nreturn {ink=Ink,sandbox=Sandbox,diagnostics")):
    assert t.count(a)==1,a
    t=t.replace(a,b)
open(f,'w',encoding='utf-8').write(t)
PY
sed -i "s/^const buildVersion=.*/const buildVersion=\"$V\";/" "$B/source/build.cjs"
node "$B/source/build.cjs" --release --legacy-limit
cp "$W/port/lang/"*.luau "$B/source/release/Perpetuity/scripts/lib/"
cp "$W/port/lang/"*.luau "$B/source/lib/"
cp -a "$B/source/release/Perpetuity/scripts/." "$D/scripts/"; cp -a "$W/upstream/source/art/InPerpetuityFonts" "$D/scripts/"
(cd "$W" && RUSTFLAGS="--remap-path-prefix=$W=perpetuity --remap-path-prefix=${CARGO_HOME:-$HOME/.cargo}=cargo --remap-path-prefix=${RUSTUP_HOME:-$HOME/.rustup}=rustup" CARGO_TARGET_DIR=$W/target cargo build --release --locked)
cp "$W/target/release/libperpetuity.so" "$W/mod.toml" "$W/icon.svg" "$D/"; cp "$W/docs/README-mod.md" "$D/README.md"
mkdir "$D/licenses"; cp "$W/LICENSE" "$D/LICENSE"; cp "$W/upstream/LICENSE" "$D/licenses/LICENSE-PERPETUITY.txt"; cp "$W/upstream/NOTICE.md" "$W/upstream/NOTICES.txt" "$W/upstream/GUIDE.md" "$D/licenses/"
cp "$W/upstream/native/"LICENSE-*.txt "$D/licenses/"
# The same scripts and licences also lie in the repository, so that PengVIn's mod browser can build it with cargo alone.
rm -rf "$W/scripts" "$W/licenses"; cp -a "$D/scripts" "$D/licenses" "$W/"
(cd "$D" && find . -type f -exec sha256sum {} + | sort -k2) > "$W/dist/SHA256SUMS.txt"; echo done: "$D"
