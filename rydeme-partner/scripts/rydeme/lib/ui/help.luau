--!nonstrict
-- Native translation of rydeme-help-centre-v2.html. Keep text in the phone font atlas.
local Phone=require("rydeme/ui/phone")
local Config=require("rydeme/core/config")
local H={}
H.descriptions={
    Moto="Motorcycle ride",Saver="Budget ride",Economy="Everyday ride",
    ["Economy XL"]="Extra room",Premium="Premium ride",
    ["Premium XL"]="Premium ride with extra room",Executive="Executive ride",
}
H.pool="2 or 3 pickups, up to 3 destinations."
local services={}
for _,service in Config.services do
    table.insert(services,Config.rideName(service.name).." / "..H.descriptions[service.name])
end
local topics={
    {title="Getting started",icon="power",
        {"How do I start receiving rides?","Enter an eligible vehicle, select your preferred ride types and go online. We'll notify you when a booking becomes available."},
        {"Can I use RydeME while walking?","Yes. You can review your earnings, manage your preferences and check your progress. New bookings require an eligible vehicle."},
    },
    {title="Rides and vehicles",icon="car",
        {"Why are some ride types locked?","Your vehicle, its condition and your rating affect access. Enable a lower ride type to rebuild your rating."},
        {"Can I accept multiple passengers?","Group bookings have one pickup for 2 or 3 riders. RydePool has "..H.pool},
        {"What do the ride types mean?",lines=services},
    },
    {title="Earnings and payments",icon="money",
        {"How are fares calculated?","Fares reflect distance, ride type and demand. Longer pickups, groups and RydePool pay extra. Reviews affect tips."},
        {"Why was my payout reduced?","Late pickups, vehicle damage and other applicable deductions can reduce your final payout. Review your receipt for a breakdown."},
    },
    {title="Ratings and membership",icon="star",
        {"How can I improve my rating?","After 10 rides, ratings below 4.20 get local trips. Drive smoothly and arrive on time to unlock longer rides."},
        {"How do I upgrade my membership?","Complete rides to progress through membership levels. Visit Career to review your benefits and progress."},
    },
    {title="Dispatch and demand",icon="trend",
        {"What is surge pricing?","When demand increases, eligible bookings may offer higher fares."},
        {"Why am I waiting for bookings?","Your vehicle eligibility, enabled ride types and dispatch priority can affect how quickly you receive requests."},
    },
    {title="Safety and restrictions",icon="shield",
        {"Why is my account suspended?","Safety incidents can temporarily restrict your access to new bookings. Visit Safety history to review your restrictions."},
        {"When can I drive again?","Once your suspension expires and you meet the required safety conditions, you can resume receiving bookings."},
    },
    {title="Settings and preferences",icon="settings",
        {"Can I customize my gameplay?","Yes. Visit Settings to adjust your driving experience, including fares, difficulty and notifications."},
        {"Will changing profiles affect my progress?","Lucia and Jason maintain separate driving records. Safety restrictions are shared between both profiles."},
    },
}
local tile,row,expanded,direct=0,0,0,false
function H.open(directEntry)
    tile,row,expanded,direct=1,0,0,directEntry
end
function H.close()
    tile,row,expanded,direct=0,0,0,false
end
function H.active() return tile>0 end
function H.back()
    if row>0 then row,expanded=0,0 return true end
    local stay=not direct
    H.close()
    return stay
end
function H.select()
    if row==0 then row=1
    elseif row==#topics[tile]+1 then H.back()
    else expanded=if expanded==row then 0 else row end
end
function H.move(dx,dy)
    if row>0 then row=math.clamp(row+dy,1,#topics[tile]+1)
    elseif dy~=0 then
        if tile==7 and dy<0 then tile=5
        elseif tile+dy*2>0 then tile=math.min(7,tile+dy*2) end
    elseif tile<7 then
        tile=tile-(tile-1)%2+(if dx>0 then 1 else 0)
    end
end

local white,muted,purple,pink={244,235,255},{142,129,169},{159,78,247},{255,54,154}
local card,accent={3,2,5},{10,4,17}
local function wrap(text,width,size)
    local lines={}
    local line=""
    for word in text:gmatch("%S+") do
        local nextLine=if line=="" then word else line.." "..word
        if line~="" and Phone.width(nextLine,"regular",size)>width then
            table.insert(lines,line)
            line=word
        else line=nextLine end
    end
    table.insert(lines,line)
    return lines
end
for i,t in topics do
    for _,q in ipairs(t) do q.lines=q.lines or wrap(q[2],552,25) end
end
function H.draw(a,label,glyph)
    local function box(x,y,w,h,on,fill)
        if not on and not fill and Phone.menu("panel",x,y,w,h,nil,a) then return end
        Phone.round_rect(x,y,w,h,22,if on then pink else {18,11,25},a)
        local b=if on then 4 else 2
        Phone.round_rect(x+b,y+b,w-2*b,h-2*b,20,fill or (if on then {23,7,40} else card),a)
    end
    local function icon(name,x,y)
        local safety=name=="shield"
        Phone.round_rect(x,y,52,52,15,if safety then {32,6,13} else {19,7,35},a)
        glyph(name,x+26,y+26,34,if safety then pink else purple,a)
    end
    Phone.round_rect(40,131,58,58,16,card,a)
    glyph("back",69,160,33,white,a)
    label(117,160,"Help Centre",40,520,white,a)
    if row==0 then
        box(40,222,610,171,false,accent)
        icon("help",566,250)
        label(68,269,"How can we help?",35,466,white,a)
        Phone.line(68,320,"Everything you need to know about","regular",24,muted,a)
        Phone.line(68,353,"driving with RydeME.","regular",24,muted,a)
        label(40,443,"Browse by topic",30,430,white,a)
        Phone.line(650,443,"7 topics","medium",23,muted,a,"right")
        for i,t in topics do
            local x,y=40+(i-1)%2*313,485+math.floor((i-1)/2)*181
            local wide=i==7
            local w=if wide then 610 else 297
            box(x,y,w,if wide then 104 else 165,tile==i)
            icon(t.icon,x+18,y+(if wide then 26 else 16))
            glyph("chevron",x+w-32,y+(if wide then 52 else 42),27,muted,a)
            local tx,ty=x+(if wide then 90 else 17),y+(if wide then 36 else 98)
            label(tx,ty,t.title,24,if wide then 435 else 264,white,a)
            Phone.line(tx,ty+35,#t.." questions","regular",21,muted,a,nil,"topics")
        end
        return
    end
    local t=topics[tile]
    box(40,224,610,137,false,if tile==6 then {20,4,9} else accent)
    icon(t.icon,62,266)
    label(140,269,t.title,33,482,white,a)
    Phone.line(140,316,#t.." questions  /  Choose a question","regular",23,muted,a)
    local y=395
    for i=1,#t do
        local q=t[i]
        local h=if expanded==i then 120+35*#q.lines else 100
        box(40,y,610,h,row==i)
        label(66,y+50,q[1],26,510,white,a)
        Phone.rect(595,y+48,24,4,purple,a)
        if expanded~=i then Phone.rect(605,y+38,4,24,purple,a)
        else
            for j,line in q.lines do Phone.line(66,y+75+35*j,line,"regular",Phone.fit(line,"regular",25,552),muted,a) end
        end
        y+=h+20
    end
    box(40,y,610,84,row==#t+1)
    glyph("back",84,y+42,30,purple,a)
    label(115,y+42,"All topics",26,460,white,a)
end
return H
