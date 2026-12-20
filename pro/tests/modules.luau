for k,v in loaders do
    if k~="rdyeme_partner" then require(k) end
end
print("loaded modules")
