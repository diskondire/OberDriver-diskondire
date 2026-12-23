"""Offline rehearsal only. Source is a flat fixture, never a game directory.
story.json represents a successful save_get result, or JSON null for confirmed absence.
No save decoder, payment hooks or automatic install. Output goes to a separate directory.
"""
import json
import math
import os
from pathlib import Path
import re
import tempfile

STORE = "rdyeme_partner.json"
SNAP = "rdyeme_drivers.json"
SLOTS = "rdyeme_profiles_v1"
FIELDS = ("v stars reviews rides meters money best day day_rides day_money day_seconds "
          "accepted declined expired cancelled goalDay daily week weekly areas").split()


def require(condition, reason="Invalid legacy data"):
    if not condition:
        raise ValueError(reason)


def unique(pairs):
    data = dict(pairs)
    require(len(data)==len(pairs), "Duplicate keys")
    return data


def decode(raw):
    return json.loads(raw,object_pairs_hook=unique)


def encode(obj):
    return json.dumps(obj,ensure_ascii=False,allow_nan=False,separators=(",",":")).encode()


def nodes(value, depth=0):
    require(depth<=8)
    if type(value) is dict:
        for key in value:
            require(0<len(key.encode())<=128 and "\0" not in key)
        return 1+sum(nodes(v,depth+1) for v in value.values())
    if type(value) is list:
        return 1+sum(nodes(v,depth+1) for v in value)
    if type(value) is str:
        require("\0" not in value and len(value.encode())<=16384)
    else:
        require(type(value) in (bool,int,float) and math.isfinite(value) and abs(value)<2**53)
    return 1


def stats(data):
    require(type(data) is dict and set(data)==set(FIELDS) and data["v"]==3, "Require complete v3 counters")
    for k in FIELDS[:-1]:
        require(type(data[k]) is int and (-1 if k=="day_seconds" else 0)<=data[k]<=2147483647)
    require(data["reviews"]<=data["stars"]<=5*data["reviews"])
    require(data["day_rides"]<=data["rides"] and data["day_money"]<=data["money"])
    areas = data["areas"]
    require(type(areas) is str and len(areas)<=3329)
    seen = set()
    for item in areas.split(",") if areas else []:
        require(re.fullmatch("[0-9A-F]{8}:[1-9][0-9]{0,9}",item))
        require(item[:8] not in seen and int(item[9:])<=data["rides"])
        seen.add(item[:8])
    return encode({k:data[k] for k in FIELDS}).decode()


def receipts(store, prefix, counters):
    head = store.get(prefix+"pro_history_count",{"n":0})
    require(type(head) is dict and type(head.get("n")) is int and 0<=head["n"]<=256)
    keys = {k for k in store if k.startswith(prefix+"pro_trip_")}
    require(len(keys)==head["n"],"Orphan or missing receipt")
    rides = money = 0
    for i in range(1,head["n"]+1):
        row = store.get(prefix+"pro_trip_"+str(i))
        require(type(row) is dict and type(row.get("id")) is int and row.get("id")==i and type(row.get("status")) is str)
        require(type(row.get("total")) is int and row["total"]>=0)
        if row["status"]=="Completed":
            rides += 1
            money += row["total"]
        else:
            require(row["total"]==0)
    require(rides<=counters["rides"] and money<=counters["money"],"History exceeds counters")


def validate(store):
    require(type(store) is dict and len(store)<=256 and len(encode(store))<=65536)
    for key,value in store.items():
        require(0<len(key.encode())<=128 and "\0" not in key and nodes(value)<=1024)
    for key in ("pro_settings_v1","rdyeme_second_preferences","pro_disabled","rdyeme_second_services","rdyeme_safety_v1",SLOTS):
        require(type(store.get(key,{})) is dict)
    for key in ("pro_disabled","rdyeme_second_services"):
        require(all(type(v) is bool for v in store.get(key,{}).values()))
    for key in ("pro_settings_v1","rdyeme_second_preferences"):
        prefs=store.get(key,{})
        require(prefs.get("length","Any") in ("Short","Long","Any"))
        require(all(type(prefs.get(k,True)) is bool for k in ("group","shared")))
    safety=store.get("rdyeme_safety_v1",{})
    require(type(safety.get("wanted",False)) is bool)
    for key in ("left","window","strikes"):
        require(type(safety.get(key,0)) in (int,float) and safety.get(key,0)>=0)
    slots=store[SLOTS]
    require(type(slots.get("schema")) is int and slots.get("schema")==1 and slots.get("migration")=="complete")
    require(type(slots.get("created",False)) is bool)
    for i,key in enumerate(("lucia","stats"),1):
        rev=slots.get(f"rev{i}",0)
        require(type(rev) is int and rev>=0)
        prefix="" if i==1 and rev==0 else f"p{i}_{rev}_"
        if i==2 and not slots.get("created"):
            if key in slots:
                require(decode(slots[key])==empty())
            receipts(store,prefix,empty())
            continue
        require(type(slots.get(key)) is str)
        data=decode(slots[key])
        require(stats(data)==slots[key])
        receipts(store,prefix,data)


def empty():
    return dict(dict.fromkeys(FIELDS,0),v=3,areas="")


def durable(path, raw):
    with path.open("xb") as f:
        f.write(raw)
        f.flush()
        os.fsync(f.fileno())
    require(path.read_bytes()==raw)


def migrate(source: Path, output: Path, publish=os.replace):
    require(source!=output and not output.is_symlink())
    if output.exists():
        current=output/STORE
        require(current.is_file() and not current.is_symlink(),"Incomplete output, restore backup")
        validate(decode(current.read_bytes()))
        return current
    originals={}
    for path in source.iterdir():
        require(path.is_file() and not path.is_symlink())
        originals[path.name]=path.read_bytes()
    require(SNAP not in originals or STORE in originals,"Snapshot without partner store")
    require("story.json" in originals, "Missing readable story evidence")
    with tempfile.TemporaryDirectory(dir=output.parent) as folder:
        stage=Path(folder)/"stage"
        backup=stage/"backup"
        backup.mkdir(parents=True)
        for name,raw in originals.items():
            durable(backup/name,raw)
        store=decode(originals.get(STORE,b"{}"))
        require(type(store) is dict and len(originals.get(STORE,b""))<=65536)
        slots=store.setdefault(SLOTS,{})
        require(type(slots) is dict and not {"lucia","schema","migration"} & slots.keys())
        story=decode(originals["story.json"])
        lucia=stats(empty() if story is None else story)
        if SNAP in originals:
            snapshot=decode(originals[SNAP])
            require(type(snapshot) is dict and set(snapshot)=={"drivers"})
            drivers=snapshot["drivers"]
            require(type(drivers) is dict and drivers.get("version")==1 and set(drivers)<= {"version","Lucia","Jason"})
            require(type(drivers.get("Lucia")) is str and stats(decode(drivers["Lucia"]))==lucia,"Lucia snapshot conflict")
            require(drivers.get("Jason")== (slots.get("stats") if slots.get("created") else None),"Jason snapshot conflict")
        slots.update(schema=1,migration="complete",lucia=lucia)
        validate(store)
        durable(stage/STORE,encode(store))
        validate(decode((stage/STORE).read_bytes()))
        require({p.name:p.read_bytes() for p in source.iterdir()}==originals,"Source changed")
        publish(stage,output)
    return output/STORE
