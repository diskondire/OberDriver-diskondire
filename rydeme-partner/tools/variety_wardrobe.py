"""Build a private Stage C pack from the SDK and reviewed local appearance evidence."""
import argparse
import json
from pathlib import Path

from classify_wardrobe import JOBS, appearance, build as contexts, everyday_jobs, strict_cue
from export_wardrobe import TOOLS, approved_looks, modules, requests, resolve, verify
from native_wardrobe import expansion
from validate_wardrobe import check, load_catalogue, rows


def alternate_jobs(row, look, candidate, specialized):
    key, outfit = look["key"], look["outfit"]
    tag, cue = appearance(row, look), strict_cue(look)
    check(look["evidence"] in ("match", "pilot match") and candidate["witness"]
          and candidate["key"] == key and candidate["outfit"] == outfit
          and candidate["tag"] == tag and candidate["cue"] == cue
          and look["screen"] == candidate["screen"] and look["screen"] in ("everyday", "sport")
          and "uniform" not in tag and tag != "marine gear" and cue != "equipment",
          key, "alternate evidence mismatch")
    jobs = [job for job in candidate["shared_jobs"] if job in JOBS[tag] and job not in ("Business","Nightlife")]
    for job in ("Business", "Nightlife"):
        if job in JOBS[tag] and (key, outfit, job) in specialized:
            jobs.append(job)
    if look["screen"] == "sport":
        return ["Leisure"] if "Leisure" in jobs and tag == "sport" else []
    return everyday_jobs(tag, cue, jobs)


def build(root, evidence):
    _, phases, shortlist, outfits, db, records = load_catalogue(root)
    selected = expansion(shortlist, phases, "C")
    approved = approved_looks(outfits, phases)
    looks = {(r["key"], r["outfit"]):r for r in outfits}
    handoff = json.loads((evidence/"handoff.json").read_text(encoding="utf-8"))["models"]
    roster = {m["key"]:m for m in handoff}
    check(len(roster) == len(handoff) and roster.keys() == selected.keys(), "variety", "roster mismatch")
    review = json.loads((evidence/"business-nightlife.json").read_text(encoding="utf-8"))
    specialized = {(r["key"], r["outfit"], r["purpose"]) for r in review
                   if r["exact"] and r["in_tag_jobs"] and r["status"] == "review only"}
    heads = {"0x"+r["pair"] for r in rows(root/"local/combined/Item-variants.csv") if r["slot"]=="heads"}
    extras, config = {}, {"phases":list(set(selected.values())), "models":[]}
    for row in shortlist:
        key = row["key"]
        if key not in selected:
            continue
        m = roster[key]
        check(m["outfit"] == row["preferred_id"] and m["phase"] == selected[key], key, "preferred mismatch")
        ids = [row["model"], "preferred"]
        if selected[key] != 5:
            for alt in m["alternatives"]:
                if alt["screen"] == "sport" and selected[key] != 3:
                    continue
                oid = alt["outfit"]
                jobs = alternate_jobs(row, looks[key,oid], alt, specialized)
                if jobs:
                    ids.append(oid)
                    extras[key,oid] = alt, jobs
        config["models"].append(ids)

    models = list(resolve(requests(config, shortlist, phases, approved), phases, approved, db, records))
    for model in models:
        key = model["model"]
        for i, look in enumerate(model["looks"]):
            source = roster[key]
            if i:
                source, jobs = extras[key,look["outfit"]]
                check(source["pairs"] == look["pairs"], key, "alternate component order mismatch")
                look.update(verified=True, jobs=jobs, tag=source["tag"], cue=source["cue"])
            head, = [p for p in look["pairs"] if p in heads]
            check(head == source["head_pair"], key, "wrong head component")
            look["family"] = head

    batches = list(modules(models))
    names = {1:"phase_one_69", 2:"phase_two", 3:"phase3_01", 4:"phase4_02", 5:"phase_five"}
    check(len(batches) == len(names), "variety", "phase exceeds module limit")
    verify(batches)
    output = TOOLS.parent/"dist/wardrobe/variety_c"
    check(output.resolve() == output, output, "redirected export")
    contexts(root, output, "C", variety=True)
    files = {names[group[0]["phase"]]+".luau":source.encode() for group,source in batches}
    files["selector.luau"] = (TOOLS/"wardrobe_selector.luau").read_bytes()
    for name, data in files.items():
        path = output/name
        check(not path.is_symlink() and (not path.exists() or path.read_bytes()==data), name, "conflicting export")
        if not path.exists():
            with path.open("xb") as stream:
                stream.write(data)
    print("Variety models, alternates, models with alternates", len(models), len(extras), len({k for k,_ in extras}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wardrobe", type=Path)
    parser.add_argument("evidence", type=Path)
    args = parser.parse_args()
    build(args.wardrobe.resolve(), args.evidence.resolve())
