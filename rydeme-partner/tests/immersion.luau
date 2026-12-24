local db=require("rydeme/passengers/passers")
local key,counts={},{}
local total=0
for hash,style in db do
    key[style]=hash
    counts[style]=(counts[style] or 0)+1
    total+=1
end
check(total==417 and counts.formal==2 and counts.unknown==50 and counts.business==3 and counts.marine==6 and counts.club==2 and counts.arts==2 and counts.outdoor==7 and counts.excluded==38,"catalogue coverage")
local peds=loaders["rydeme/passengers/peds"]()
local crowd={}
local scans,reads=0,0
local function setCrowd(styles)
    table.clear(crowd)
    for i,style in styles do crowd[i]=tostring(i) end
    vise.native.call=function(name,sig,id)
        check(name=="ENTITY::GET_ENTITY_MODEL","model reads only")
        reads+=1
        return key[styles[tonumber(id)]] or "not eligible"
    end
end
loaded.vise_helpers.entity_coords=function(id) return true,tonumber(id),0,0 end
peds.scan=function() scans+=1 return {handles=crowd} end
local unsafe=nil
peds.ordinary=function(id) return id~=unsafe end
local function pick(purpose,service,skip,other)
    return peds.passer_by(0,0,0,120,nil,skip,{purpose=purpose,rideId=service},other)
end
setCrowd({"excluded","missing","unknown"})
check(pick("Business","Executive")=="3","safe unclassified fallback")
unsafe="3"
check(pick("Business","Executive")==nil,"no safe donor")
unsafe=nil
setCrowd({"formal","casual","visitor"})
check(pick("Business","Executive",key.formal,key.casual)=="3","two group exclusions")
setCrowd({"formal"})
check(pick("Business","Premium",key.formal)=="1","sparse donor reuse")
setCrowd({"casual","formal"})
local function rate(service)
    local matches=0
    for i=1,1000 do
        if pick("Business",service)=="2" then matches+=1 end
    end
    return matches
end
math.randomseed(589)
local expected=math.random()
math.randomseed(589)
local lite,go,black=rate("Saver"),rate("Economy"),rate("Executive")
check(lite==1000 and go==1000 and black==1000,"job takes precedence over service")
check(math.random()==expected,"dispatch RNG remains independent")
for purpose,style in {Nightlife="evening",Shopping="shopping",Leisure="sport",Hospitality="visitor",
    ["Airport transfer"]="visitor",["Residential commute"]="formal",["Transport connection"]="casual"} do
    setCrowd({"unknown",style})
    local matches=0
    for i=1,300 do if pick(purpose,"Economy")=="2" then matches+=1 end end
    check(matches==300,purpose)
end
for purpose,style in {Business="business",Leisure="outdoor",Shopping="arts",Resort="marine"} do
    setCrowd({"unknown","casual",style})
    check(pick(purpose,"Saver")=="3",purpose.." expanded styles")
end
setCrowd({"unknown","smart","formal"})
unsafe="3"
check(pick("Business","Economy")=="2","unsafe direct match skipped")
unsafe=nil
setCrowd({"unknown","visitor","sport"})
check(pick("Shopping","Economy")=="2","related over generic")
setCrowd({"formal","shopping","unknown"})
check(pick("Shopping","Executive")=="2","job overrides service")
setCrowd({"beach","smart","casual"})
check(pick("Standard","Executive")=="2","service fallback")
local dense=table.create(64,"unknown")
dense[64]="formal"
setCrowd(dense)
scans,reads=0,0
check(pick("Business","Economy")=="64" and scans==1 and reads==64,"last available match")
setCrowd(table.create(64,"formal"))
scans,reads=0,0
for i=1,100 do pick("Business","Premium") end
check(scans==100 and reads==500,"one near scan and at most four extra model reads")
peds.served("previous",key.formal)
setCrowd({"casual","formal"})
check(pick("Business","Saver")=="2","previous model still beats generic")
setCrowd({"formal","smart"})
check(pick("Business","Saver")=="2","fresh direct match preferred")
print("Business formal matches / 1000",lite,go,black,"dense scans/reads",scans,reads)
