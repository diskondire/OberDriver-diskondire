assert(M.quote("RydeBus",6,805,300,1)==nil)
local total=0
local function run(n,reverse,mode,show)
    local menu=session()
    local function click(action,arg,expected)
        local state,result=menu(action,arg)
        assert(state==expected,action.." expected "..expected.." got "..state)
        if show then print(action,state,result or "") end
        return result
    end
    for _,other in {"Taxi","RydeBus","RydeGo","RydeXL"} do
        assert(menu("open",other)=="Developer")
    end
    click("open","RydeVans","Vehicle")
    assert(menu("select","mock:Rental Bus")=="Vehicle")
    click("select","mock:Vapid Shuttle","Route")
    local a,b=5585,6185
    if reverse then a,b=b,a end
    for _,invalid in {{8841,b,n},{a,8841,n},{a,a,n},{a,b,6},{a,b,3}} do
        assert(menu("book",{from=invalid[1],to=invalid[2],count=invalid[3],metres=805})=="Route")
    end
    if show then print("Vapid Shuttle",n,"riders",a,"to",b) end
    click("book",{from=a,to=b,count=n,metres=805},"Board")
    local seats={}
    for i=1,n do seats[n-i]="mock"..i end
    if mode=="partial" then
        seats[0]=nil
        click("depart",seats,"Cleanup")
    elseif mode=="cancel" then
        click("back",nil,"Cleanup")
    else
        click("depart",seats,"Travel")
        if mode=="lost" then
            seats[0]=nil
            click("sample",seats,"Cleanup")
        elseif mode=="abort" then
            click("cancel",nil,"Cleanup")
        else
            click("sample",seats,"Travel")
            click("arrive",if mode=="wrong" then 8841 else b,"Cleanup")
        end
    end
    assert(menu("open","RydeVans")=="Cleanup")
    assert(menu("back")=="Cleanup")
    click("released",false,"Cleanup")
    local result=click("released",true,"Developer")
    assert(result==(if mode=="pass" then "complete" else "failed"))
    assert(menu("released",true)=="Developer")
    assert(menu("open","RydeVans")=="Vehicle" and menu("back")=="Developer")
    total+=1
end
for _,n in {4,5} do
    for _,reverse in {false,true} do
        for _,mode in {"pass","cancel","partial","lost","abort","wrong"} do
            run(n,reverse,mode,n==5 and not reverse and mode==demo)
        end
    end
end
assert(total==24)
print(total,"RydeVans-only cases passed")
