-- Reproduce a missing VISE launch count and absent focus on foot.
local api=vise.gameui.phone
local clone=0xA4FEB6F7
local fill=1
local rows={{slot=12,custom=false,id=clone,tile_id=clone},{slot=13,custom=true,id=7,tile_id=clone}}
api.app_poll=function() return 0 end
api.screen_state=function()
    return {focused_app_kind="none",focused_slot=-1,focused_app_id=0,home_fill_generation=fill}
end
api.home_apps=function() return rows end
local original=vise.native.call
local slot=nil
vise.native.call=function(name,sig,...)
    if name=="UIEVENTS::EVENTS_UI_PEEK_MESSAGE" and slot then
        local _,msg=...
        buffer.writeu32(msg,0,0x984750E7)
        buffer.writeu32(msg,4,slot)
        buffer.writeu32(msg,8,clone)
        pending,slot=false,nil
        return true
    end
    return original(name,sig,...)
end
local function focus(n)
    phone,slot=true,n
    table.clear(lines)
    event(0)
end
local function launch()
    event(0xE15DE0A1)
    frame(2.6)
end
cab=nil
frame()
focus(13)
focus(12)
launch()
check(next(lines)==nil,"stock Settings stays stock")
focus(13)
fill+=1
launch()
check(next(lines)==nil,"a refill invalidates old focus")
focus(13)
rows[2].id=8
launch()
check(next(lines)==nil,"another registration cannot launch our screen")
rows[2].id=7
rows[2].locked=true
focus(13)
launch()
check(next(lines)==nil,"locked clone stays closed")
rows[2].locked=false
focus(13)
frame(1)
launch()
check(lines["Select Driver"],"on-foot launch recovers the driver chooser")
selectRow() selectRow() frame(.3)
check(lines["No vehicle"] and lines["Get in the driver seat"],"on-foot dashboard without bypassing dispatch rules")
close()
rows[2].slot=14
focus(14)
api.home_apps=function() return false,"not_found" end
launch()
check(lines["No vehicle"],"cached registration survives grid teardown for a moved tile")
close()
table.clear(lines)
phone=true
launch()
check(next(lines)==nil,"no stale registration on reopen")
print("Phone launch recovery checks",checks)
