-- Use the real layout and glyph renderer on all tabs, with a simulated screen.
local original=vise.native.call
local sprites, count, page={},0,0
vise.gameui.picture_load=function(_,name) sprites[name]=true return name end
vise.native.call=function(n,sig,...)
    if n=="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then
        local key,hash,x,y,w,h,rot,r,g,b,a,u,v,uu,vv=...
        assert(sprites[key] and w>0 and h>0 and u>=0 and v>=0 and uu<=1 and vv<=1,table.concat({key,w,h,u,v,uu,vv}," "))
        if key~="rdyeme_ui" then
            assert(x-w/2>=-0.001 and x+w/2<=1.001 and y-h/2>=-0.001 and y+h/2<=1.001,"content exceeds screen")
        end
        count+=1
        if key=="rdyeme_ui" and u==704/1024 and v==340/1024 then sprites.brand=true end
        if recordScreens then
            print("SPRITE "..page.." "..table.concat({key,x,y,w,h,r,g,b,a,u,v,uu,vv}," "))
        end
        return
    end
    return original(n,sig,...)
end
loaded.rdyeme_phone=nil
local phoneDraw=require("rdyeme_phone")
phoneDraw.frame=function(_,paint) paint() return true end
phoneDraw.game_image=noop
phoneDraw.game_ready=noop
local Screen=require("rdyeme_screen")
Screen.show(true,false)
U.clock+=.7 Screen.tick()
Screen.select(noop) U.clock+=.5
local peak=0
for i=0,5 do
    page=i
    count=0
    sprites.brand=false
    if i>1 then keys[39]=true end
    Screen.tick()
    table.clear(keys)
    check(count>10 and sprites.brand,"logo and content on page "..i)
    peak=math.max(count,peak)
    U.clock+=0.7
end
local function key(k)
    U.clock+=.5
    keys[k]=true Screen.tick() table.clear(keys)
end
local function select()
    U.clock+=.5
    Screen.select(noop)
    Screen.tick()
end
key(37) key(38) select()
key(40) key(40) select()
check(require("rdyeme_profiles").dev(),"developer screen rendered")
print("Phone sprite checks",checks,"peak",peak)
