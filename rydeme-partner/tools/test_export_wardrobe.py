"""Build-time boundaries with synthetic model/outfit identities only."""
import unittest
from collections import Counter
from hashlib import sha256
from unittest.mock import patch

from native_wardrobe import expansion
from export_wardrobe import approved_looks, modules, requests, resolve
from test_validate_wardrobe import Catalogue, KEY, OTHER, OUTFIT, SECOND, PAIRS


class Export(unittest.TestCase):
    def setUp(self):
        self.shortlist = [dict(key=KEY, model="first", preferred_id=OUTFIT, role="Example"),
                          dict(key=OTHER, model="second", preferred_id=OUTFIT, role="Example")]
        self.phases = {KEY: 1, OTHER: 5}
        self.db = Catalogue()
        rows = []
        for key, name in ((KEY, "first"), (OTHER, "second"), ("0x1000000000000000", "outside")):
            for oid, screen in ((OUTFIT, "everyday"), (SECOND, "sport"), ("0x00000003", "work review"),
                                ("0x00000004", "everyday")):
                evidence = "differs" if oid == "0x00000004" else "table only"
                rows.append(dict(key=key, outfit=oid, screen=screen, evidence=evidence))
                self.db.add(key, name, oid)
        self.approved = approved_looks(rows, self.phases)

    def select(self, models, phases=(1, 5)):
        selected = requests(dict(phases=phases, models=models), self.shortlist, self.phases, self.approved)
        return list(resolve(selected, self.phases, self.approved, self.db, Catalogue.make_records))

    def test_only_requested_records(self):
        self.assertEqual(set(self.approved), {KEY, OTHER})
        model, = self.select([["first", "preferred"]])
        self.assertEqual(model["looks"], [dict(outfit=OUTFIT, screen="everyday", pairs=["0x" + p for p in PAIRS])])
        model, = self.select([["first", "preferred", SECOND]])
        self.assertEqual([look["outfit"] for look in model["looks"]], [OUTFIT, SECOND])

    def test_reject_invalid_pilot(self):
        for models in ([], [["outside", "preferred"]], [["second", "preferred"]], [["first"]],
                       [["first", SECOND]], [["first", "preferred", OUTFIT]],
                       [["first", "preferred"], ["first", "preferred"]],
                       [["first", "preferred", "0x00000003"]], [["first", "preferred", "0x00000004"]]):
            with self.subTest(models=models), self.assertRaises(ValueError):
                self.select(models, phases=[1])

    def test_native_exclusion_is_pair_specific(self):
        digest = sha256(f"{KEY}/{SECOND}".encode("ascii")).hexdigest()
        with patch("native_wardrobe.S45_PAIR", digest):
            with self.assertRaisesRegex(ValueError, "native outfit mismatch"):
                self.select([["first", "preferred", SECOND]])
            first, other = self.select([["first", "preferred"], ["second", "preferred", SECOND]])
            self.assertEqual(first["looks"][0]["outfit"], OUTFIT)
            self.assertEqual(other["looks"][1]["outfit"], SECOND)
            self.assertIn(SECOND, self.approved[KEY])

    def test_cumulative_stages(self):
        phases = {str(p)+"-"+str(n):p for p,count in enumerate((0,69,128,198,72,54))
                  for n in range(count)}
        rows = [dict(key=k, preferred_id=OUTFIT, all_looks_pass_screen=str(p==1),
                     preferred_evidence="table only" if p in (4,5) else "match")
                for k,p in phases.items()]
        selected = expansion(rows, phases, "A")
        self.assertEqual(Counter(selected.values()), {1:69,3:198,4:72})
        with self.assertRaises(ValueError):
            expansion(rows[1:], phases, "A")
        with self.assertRaises(ValueError):
            expansion(rows + [rows[0]], phases, "A")
        self.assertEqual(Counter(expansion(rows, phases, "B").values()), {1:69,2:128,3:198,4:72})
        hold = dict(key="hair",preferred_id=OUTFIT,preferred_evidence="hair color only")
        selected = expansion(rows+[hold], {**phases,"hair":5}, "C")
        self.assertNotIn("hair", selected)
        self.assertEqual(Counter(selected.values()), {1:69,2:128,3:198,4:72,5:54})
        with self.assertRaisesRegex(ValueError,"contextual evidence"):
            expansion([{**hold,"preferred_evidence":"differs"}], {"hair":5}, "C")
        mixed = next(r for r in rows if phases[r["key"]] == 2)
        with self.assertRaisesRegex(ValueError,"filtering"):
            expansion([{**mixed,"all_looks_pass_screen":"True"}], phases, "B")

    def test_wrong_model_or_missing_outfit(self):
        del self.approved[KEY][SECOND]
        with self.assertRaisesRegex(ValueError, "wrong-model"):
            self.select([["first", "preferred", SECOND]])
        self.db.exports[KEY, OUTFIT]["model"] = OTHER
        with self.assertRaisesRegex(ValueError, "identity mismatch"):
            self.select([["first", "preferred"]])

    def test_phase_and_byte_boundaries(self):
        selected = self.select([["first", "preferred"], ["second", "preferred"]])
        self.assertEqual(len(list(modules(selected))), 2)
        selected[1]["phase"] = 1
        (_, source), = modules(selected)
        limit = len(source.encode())
        self.assertEqual(len(list(modules(selected, limit))), 1)
        split = list(modules(selected, limit - 1))
        self.assertEqual(len(split), 2)
        self.assertTrue(all(len(s.encode()) < limit for _, s in split))
        with self.assertRaisesRegex(ValueError, "watcher limit"):
            list(modules(selected, 100))


if __name__ == "__main__":
    unittest.main()
