"""Passenger eligibility overlay. Preserve the source catalogue and all SDK records."""
from collections import Counter
from hashlib import sha256

# Private NPC-Wardrobe evidence S45. One specific model/outfit lost a component
# in 12/12 retained readbacks. Keep catalogue IDs out of the public repository.
S45_PAIR = "00ac277ccb151b160447e93ee04ee6a876714ce860356f64445b8671a8904244"


# Cumulative stages. Never infer eligibility from a catalogue row count alone.
STAGES = {"A": {3:198, 4:72, 1:69}}
STAGES["B"] = {**STAGES["A"], 2:128}
STAGES["C"] = {**STAGES["B"], 5:54}


def expansion(shortlist, phases, stage):
    expected = STAGES[stage]
    selected = {}
    for row in shortlist:
        key = row["key"]
        p = phases[key]
        if p not in expected or incompatible(key, row["preferred_id"]):
            continue
        if p == 5:
            if row["preferred_evidence"] == "hair color only":
                continue
            if row["preferred_evidence"] != "table only":
                raise ValueError("unexpected contextual evidence")
        if p in (1, 2) and (row["preferred_evidence"] != "match" or
                            row["all_looks_pass_screen"] != ("True" if p == 1 else "False")):
            raise ValueError("unexpected general preferred evidence or filtering")
        if key in selected:
            raise ValueError("duplicate expansion model")
        selected[key] = p
    if Counter(selected.values()) != expected:
        raise ValueError("unexpected expansion cohort")
    return selected


def incompatible(model, outfit):
    identity = f"{model}/{outfit}".encode("ascii")
    return sha256(identity).hexdigest() == S45_PAIR
