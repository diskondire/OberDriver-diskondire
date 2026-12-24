"""Synthetic tests. No private catalogue or SDK checkout required."""
from collections import Counter
import unittest

from validate_wardrobe import EXPECTED, eligible, validate, verify_totals


KEY = "0xFFFFFFFFFFFFFFF1"
OTHER = "0xFFFFFFFFFFFFFFF2"
OUTFIT = "0x00000001"
SECOND = "0x00000002"
PAIRS = ["FFFFFFFFFFFFFFFE", "0000000000000001", "FFFFFFFFFFFFFFFE"]


class Catalogue:
    def __init__(self):
        self.records = {}
        self.exports = {}

    def add(self, key, name, outfit):
        self.records.setdefault(key, []).append(dict(model_key=key, model=name, outfit_id=outfit,
                                                     components="3", pairs=" ".join(PAIRS)))
        self.exports[key, outfit] = dict(model=key, outfit=outfit, pairs=["0x" + p for p in PAIRS])

    def looks(self, key):
        return self.records[key]

    def components(self, key, outfit, *, include_all):
        return (dict(pair=p) for p in PAIRS if include_all)

    def make_records(self, key, *, outfit):
        return [self.exports[key, outfit]]


class Screen(unittest.TestCase):
    def setUp(self):
        self.db = Catalogue()
        self.shortlist, self.offline, self.outfits = [], [], []
        self.add(KEY, "1", "match", True)

    def add(self, key, stage, prior, unrestricted):
        name = "example_" + key[-1]
        tier = "1 General shortlist" if stage in ("1", "2") else "2 Context shortlist"
        self.shortlist.append(dict(key=key, model=name, tier=tier, role="example", preferred_id=OUTFIT,
                                   preferred_evidence=prior, exact_readback=str(stage in ("1", "3")),
                                   all_looks_pass_screen=str(unrestricted), looks="2", ride_verification="unverified"))
        self.offline.append(dict(key=key, model=name, outfit=OUTFIT, components="3", prior=prior, stage=stage,
                                 all_outfits_pass=str(unrestricted), data_checks="pass", native_passenger_test="not run"))
        self.outfits.append(dict(key=key, model=name, outfit=OUTFIT, screen="everyday", evidence=prior))
        self.outfits.append(dict(key=key, model=name, outfit=SECOND, evidence="table only",
                                 screen="sport" if unrestricted else "gear review"))
        for oid in (SECOND, OUTFIT):
            self.db.add(key, name, oid)

    def run_check(self, assessment=None):
        return validate(self.shortlist, self.offline, self.shortlist if assessment is None else assessment,
                        self.outfits, self.db, Catalogue.make_records)

    def test_disjoint_phases_with_shared_outfit_ids_and_shuffled_inputs(self):
        keys = [KEY, OTHER] + [f"0x{i:016X}" for i in range(3, 7)]
        self.add(keys[1], "1", "match", False)
        self.add(keys[2], "3", "forced match", False)
        self.add(keys[3], "2", "table only", False)
        self.add(keys[4], "4", "table only", False)
        self.add(keys[5], "4", "hair color only", True)
        self.offline.reverse()
        self.outfits.reverse()
        outside = dict(key="0x0000000000000007", model="other", tier="3 Clothing review")
        self.outfits.append(dict(outside, outfit=OUTFIT, screen="sport", evidence="match"))
        assignments, counts = self.run_check(self.shortlist + [outside])
        self.assertEqual(assignments, dict(zip(keys, [1, 2, 3, 4, 5, 5])))
        self.assertEqual((counts["preferred"], counts["eligible"], counts["excluded"]), (6, 8, 4))
        self.assertEqual((counts["unrestricted"], counts["exact"], counts["preferred_pairs"]), (2, 3, 18))

    def test_exclusions_and_unknown_values(self):
        for screen in ("beach review", "work review", "coverage review", "rebuild review", "gear review"):
            self.assertFalse(eligible(dict(self.outfits[0], screen=screen)))
        self.assertFalse(eligible(dict(self.outfits[1], evidence="differs")))
        for field in ("screen", "evidence"):
            with self.assertRaisesRegex(ValueError, "unknown"):
                eligible(dict(self.outfits[0], **{field: "new label"}))
        self.outfits[0]["screen"] = "work review"
        with self.assertRaisesRegex(ValueError, "excluded preferred"):
            self.run_check()

    def test_flags_stage_and_preference(self):
        for value in ("False", "", "0", "true"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                self.run_mutation(self.offline[0], "all_outfits_pass", value)
        for row, field, value in [
                (self.offline[0], "prior", "forced match"), (self.offline[0], "outfit", SECOND),
                (self.offline[0], "stage", "3"), (self.offline[0], "stage", "0"),
                (self.shortlist[0], "exact_readback", "False"), (self.shortlist[0], "all_looks_pass_screen", "False"),
                (self.outfits[1], "evidence", "differs")]:
            with self.subTest(field=field, value=value), self.assertRaises(ValueError):
                self.run_mutation(row, field, value)
        with self.assertRaisesRegex(ValueError, "role"):
            self.run_check([dict(self.shortlist[0], role="different")])

    def run_mutation(self, row, field, value):
        original = row[field]
        try:
            row[field] = value
            self.run_check()
        finally:
            row[field] = original

    def test_duplicate_or_missing_identities(self):
        for records in (self.shortlist, self.offline, self.outfits, self.db.records[KEY]):
            records.append(records[0])
            with self.assertRaisesRegex(ValueError, "duplicate"):
                self.run_check()
            records.pop()
        with self.assertRaisesRegex(ValueError, "missing"):
            self.run_check([])
        self.db.records[KEY].pop()
        with self.assertRaisesRegex(ValueError, "missing"):
            self.run_check()

    def test_missing_keys(self):
        for row in (self.shortlist[0], self.offline[0], self.outfits[0]):
            with self.assertRaises(ValueError):
                self.run_mutation(row, "key", "")
        del self.db.records[KEY]
        with self.assertRaisesRegex(ValueError, "missing SDK key"):
            self.run_check()

    def test_wrong_model_even_when_outfit_exists_on_both(self):
        self.add(OTHER, "1", "match", True)
        for row, field, value in ((self.outfits[1], "model", "example_2"),
                                  (self.db.records[KEY][0], "model_key", OTHER),
                                  (self.db.exports[KEY, OUTFIT], "model", OTHER)):
            with self.assertRaises(ValueError):
                self.run_mutation(row, field, value)
        self.db.records[KEY].pop(0)
        with self.assertRaisesRegex(ValueError, "missing"):
            self.run_check()

    def test_malformed_nonpreferred_pairs_and_export_order_or_multiplicity(self):
        for pairs in ("", "0x1234", "G" * 16, "0" * 15):
            with self.assertRaisesRegex(ValueError, "malformed pairs"):
                self.run_mutation(self.db.records[KEY][0], "pairs", pairs)
        record = self.db.exports[KEY, OUTFIT]
        for pairs in (sorted(record["pairs"]), record["pairs"][:-1]):
            with self.assertRaisesRegex(ValueError, "preferred record"):
                self.run_mutation(record, "pairs", pairs)

    def test_count_drift_is_reported(self):
        counts = Counter(EXPECTED)
        counts["phase_1"] -= 1
        counts["phase_2"] += 1
        with self.assertRaisesRegex(ValueError, "phase_1=68.*phase_2=129"):
            verify_totals(counts)


if __name__ == "__main__":
    unittest.main()
