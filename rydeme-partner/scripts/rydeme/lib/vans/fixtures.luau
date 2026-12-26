-- Public pilot catalogue only. No private exports or changes to passenger selection.
local data=require("rydeme/pilot/phase_one_69")
local fixtures={}
for _,row in data.models do
    if row.role=="Ambient civilian" and row.style~="beach" then
        for _,look in row.looks do
            if look.outfit==row.preferred and data.allow[row.model][look.outfit] and #look.pairs>0 then
                table.insert(fixtures,{model=row.model,outfit=look.outfit,pairs=look.pairs})
                break
            end
        end
    end
    if #fixtures==16 then break end
end
assert(#fixtures==16,"van_catalogue_incomplete")
return fixtures
