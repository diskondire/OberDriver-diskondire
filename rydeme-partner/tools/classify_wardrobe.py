"""Build local purpose allowlists from NPC-Wardrobe preferred outfits."""
import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path
from validate_wardrobe import rows, phase, check, boolean
from catalogues import style
from native_wardrobe import incompatible, expansion, STAGES

# Eligibility is per preferred outfit. Role and model hints disambiguate uniforms
# and otherwise ambiguous looks, never qualify a passenger for Business alone.
COMMUTE = "Residential commute"
AIR = "Airport transfer"
TRANSIT = "Transport connection"
STAYS = "Hospitality"
JOBS = {
    "business": ["Business", COMMUTE, AIR, TRANSIT, STAYS, "Standard"],
    "smart": ["Business", COMMUTE, AIR, TRANSIT, STAYS, "Shopping", "Standard"],
    "evening": ["Nightlife", STAYS, "Resort"],
    "dressy": ["Nightlife", STAYS, "Shopping", "Resort", "Standard", AIR],
    "casual": ["Shopping", COMMUTE, TRANSIT, "Standard", "Leisure", AIR, STAYS],
    "relaxed": ["Shopping", "Standard", "Leisure", "Resort"],
    "outdoor": ["Leisure", COMMUTE],
    "beach": ["Leisure", "Resort"],
    "sport": ["Leisure"],
    "work uniform": [COMMUTE],
    "service uniform": [COMMUTE, STAYS],
    "retail uniform": [COMMUTE, "Shopping"],
    "transport uniform": [COMMUTE, TRANSIT],
    "flight uniform": [AIR, TRANSIT],
    "marine gear": ["Leisure", "Resort"],
    "venue uniform": ["Leisure", COMMUTE],
    "bar uniform": ["Nightlife", COMMUTE],
}


def garments(look):
    return {re.sub(r" \d+$", "", x.lower()) for x in look["garments"].split(" | ")}


def strict_cue(look):
    """Use named items on this exact outfit. Job permissions remain independent."""
    items = garments(look)
    if items & {"life vest", "hi-vis vest", "safety helmet", "medical coat", "covers shoes",
                "chemical gloves", "disposable gloves", "work gloves"}:
        return "equipment"
    if items & {"sports tank top", "sports shorts", "track shorts", "track pants",
                "track jacket", "sports goggles", "motocross boots", "sport suit"}:
        return "athletic"
    if items & {"mini dress", "cocktail dress", "wrap dress", "jumpsuit dress",
                "blouson dress", "tube skirt", "corset bodice", "bustier bodice"}:
        return "evening"
    if items & {"flip-flops shoes", "sandals shoes", "sun dress", "neck towel", "bucket hat"}:
        return "summer"
    return "ordinary"


def appearance(row, look):
    role, name = row["role"], row["model"]
    g = garments(look)
    def has(*items):
        return not g.isdisjoint(items)

    if has("life vest"):
        return "marine gear"
    if has("medical coat","chemical gloves","disposable gloves","covers shoes",
           "work gloves","work shorts","hi-vis vest"):
        return "work uniform"
    if "airlineattendant" in name:
        return "flight uniform"
    if has("duty shirt") or "_uniform_" in name:
        if role in ("Transport staff","Vehicle operator"):
            return "transport uniform"
        if role=="Hotel staff":
            return "service uniform"
        return "work uniform"
    if look["screen"]=="sport" or has("sports tank top","sports shorts","track shorts",
                                      "track pants","sports goggles","motocross boots"):
        return "sport"
    if has("bow tie") or re.search("waitingstaff|housekeeper|hotelstaffbell|valet",name):
        return "service uniform"
    if has("polo t-shirt") or (has("tie") and not has("suit jacket","blazer jacket")):
        if "countryclubstaff" in name:
            return "venue uniform"
        if role=="Bar staff":
            return "bar uniform"
        if role in ("Hotel staff","Restaurant staff","Food service","Cafe staff"):
            return "service uniform"
        if role in ("Attraction staff","Sport venue staff"):
            return "venue uniform"
        if role in ("Retail staff","Shopkeeper"):
            return "retail uniform"
    if "countryclubstaff" in name and has("boat shoes"):
        return "venue uniform"
    if has("cocktail dress","mini dress","corset bodice","bodysuit lingerie"):
        return "evening"
    if has("biker vest","combat boots","riding boots","hiking boots","logger boots","cargo pants"):
        return "outdoor"
    if has("pyjama pants","slippers shoes"):
        return "relaxed"
    if has("flip-flops shoes","sandals shoes","sun dress","neck towel","bucket hat"):
        return "beach" if "beach" in name or "swim" in name else "relaxed"
    if has("casual cap") and ("beach" in name or "swim" in name):
        return "beach"
    if has("casual cap") and has("cargo shorts"):
        return "relaxed"
    if has("hotpants shorts","cropped tank top","crop shirt","crop t-shirt"):
        return "evening" if "nightlife" in name or role in ("Bar staff","Club staff") else "relaxed"
    if has("jeans","leggings") or any("shorts" in item for item in g):
        if "nightlife" in name or role in ("Bar staff","Club staff"):
            return "evening"
        return "relaxed" if any("shorts" in item for item in g) else "casual"

    tailored = has("dress pants","pencil skirt","chinos pants","cropped pants")
    jacket = has("suit jacket","blazer jacket")
    shirt = has("dress shirt","blouse shirt")
    shoes = has("brogues shoes","oxford shoes","monk shoes","derby shoes","loafers shoes","courts shoes")
    if not has("casual cap","hat","clogs shoes","pullover hoodie","zip hoodie","casual tank top"):
        if (jacket and (tailored or shirt)) or (shirt and (tailored or has("tie"))):
            return "business"
        if (shirt and shoes) or (tailored and shoes and has("polo t-shirt","casual shirt","crewneck t-shirt")):
            return "smart"
    if jacket or shirt or shoes or has("pencil skirt","tube skirt"):
        return "dressy"
    if "nightlife" in name or role=="Club staff":
        return "evening"
    if "beach" in name or "swim" in name:
        return "beach"
    if has("cowboy boots","biker boots","field jacket"):
        return "outdoor"
    return "casual"


def classify(row, look):
    old=style(row["model"])
    tag=appearance(row,look)
    return ("unknown" if old=="excluded" else old),tag,JOBS[tag]


def pending_jobs(role, tag):
    """Only narrow existing attire permissions for the table-only contextual trial."""
    if tag == "sport":
        purpose = "Leisure"
    elif COMMUTE in JOBS[tag]:
        purpose = COMMUTE
    else:
        purpose = {
            ("Bar staff", "evening"): "Nightlife",
            ("Salon or spa staff", "dressy"): "Shopping",
            ("Cafe staff", "relaxed"): "Leisure",
            ("Vehicle services", "relaxed"): "Leisure",
        }.get((role, tag))
    check(purpose in JOBS[tag], tag, "unmapped contextual role")
    return [purpose]


def everyday_jobs(tag, cue, jobs):
    """Ordinary trips share civilian looks. Never broaden a uniform or equipment hold."""
    if tag in {"business","smart","dressy","casual","relaxed","outdoor","evening","beach"} and cue!="equipment":
        return list(dict.fromkeys([*jobs, "Standard", "Shopping", COMMUTE, TRANSIT]))
    return jobs


def build(root, out, stage=None, variety=False):
    folder=root/"local/passenger-review"
    selected={r["key"]:phase(r["stage"],boolean(r["all_outfits_pass"],"all_outfits_pass"))
              for r in rows(folder/"offline/Offline-results.csv")}
    candidates=list(rows(folder/"Ride-test-shortlist.csv"))
    if stage:
        selected=expansion(candidates,selected,stage)
    shortlist={r["key"]:r for r in candidates if r["key"] in selected and (stage or selected[r["key"]] in (3,4))}
    audit=[]
    lines=["-- NPC-Wardrobe local Developer purpose rules","return {"]
    counts=Counter()
    strict_counts=Counter()
    for look in rows(folder/"Outfit-assessment.csv"):
        row=shortlist.get(look["key"])
        if not row or look["outfit"]!=row["preferred_id"]:
            continue
        check(look["screen"] in ("everyday","sport") and look["evidence"]!="differs",row["key"],"unsafe outfit")
        check(look["evidence"]==row["preferred_evidence"],row["key"],"preferred evidence mismatch")
        if incompatible(row["key"], look["outfit"]):
            continue
        old,tag,jobs=classify(row,look)
        if selected[row["key"]] == 5:
            check(look["evidence"] == "table only",row["key"],"unverified context evidence")
            jobs=pending_jobs(row["role"],tag)
        cue=strict_cue(look)
        if variety and selected[row["key"]]!=5:
            jobs=everyday_jobs(tag,cue,jobs)
        counts.update(jobs)
        if cue!="equipment":
            strict_counts.update(jobs)
        audit.append(dict(model=row["model"],key=row["key"],phase=selected[row["key"]],outfit=look["outfit"],
                          previous=old,role=row["role"],cues=look["cues"],garments=look["garments"],
                          classification=tag,strict_cue=cue,purposes=" | ".join(jobs)))
        allowed=",".join("["+json.dumps(job)+"]=true" for job in jobs)
        lines.append('["'+row["key"]+'"]={outfit='+look["outfit"]+',tag='+json.dumps(tag)+',jobs={'+allowed+'},cue='+json.dumps(cue)+'}, -- vise-validate: model-hash')
    check(len(audit)==len({r["key"] for r in audit}),folder,"duplicate preferred outfit")
    if stage:
        check(len(audit)==len(selected) and {r["key"] for r in audit}==set(selected),folder,"incomplete rules")
    check(sum(1 for r in audit if r["phase"] in (3,4))==270 and
          sum(r["previous"]=="unknown" for r in audit if r["phase"] in (3,4))==183,
          folder,"unexpected candidate counts")
    check(all("Business" not in row["purposes"] for row in audit
              if "uniform" in row["classification"] or row["classification"]=="marine gear"),
          folder,"uniform in Business")
    check(len(counts)==10 and min(counts.values())>=3,folder,"insufficient eligible riders")
    check(strict_counts.keys()==counts.keys() and min(strict_counts.values())>=3,
          folder,"insufficient Strict riders after equipment filter")
    out.mkdir(parents=True,exist_ok=True)
    data=("\n".join(lines)+"\n}\n").encode()
    path=out/"context.luau"
    check(len(data)<=262144 and not path.is_symlink() and (not path.exists() or path.read_bytes()==data),
          out,"unsafe or conflicting context module")
    if not path.exists():
        path.write_bytes(data)
    with (out/"contexts.csv").open("w",newline="",encoding="utf-8") as stream:
        writer=csv.DictWriter(stream,fieldnames=list(audit[0]))
        writer.writeheader()
        writer.writerows(audit)
    print(counts)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root",type=Path)
    parser.add_argument("--expand",choices=STAGES)
    args=parser.parse_args()
    name="context_"+args.expand.lower() if args.expand else "context"
    build(args.root,Path(__file__).resolve().parents[1]/"dist/wardrobe"/name,args.expand)
