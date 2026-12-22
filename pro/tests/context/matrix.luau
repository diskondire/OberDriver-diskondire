
for i=1,5000 do tick(1/60) if finished then break end end
check(finished and n==31 and not next(roads) and peakLive<=1,"30 matrix probes")
unload()
check(not next(roads),"no orphan routes")
