import unittest
from classify_wardrobe import appearance, JOBS, pending_jobs, strict_cue, everyday_jobs
from variety_wardrobe import alternate_jobs


def classify(garments, role="Retail staff", name="shopkeeper"):
    return appearance(dict(role=role, model=name), dict(screen="everyday", garments=garments))


class OutfitRules(unittest.TestCase):
    def test_general_trips_share_civilians_without_broadening_specials(self):
        jobs = everyday_jobs("outdoor","ordinary",JOBS["outdoor"])
        self.assertTrue({"Standard","Residential commute","Shopping","Transport connection"} <= set(jobs))
        self.assertFalse({"Business","Nightlife"} & set(jobs))
        for tag in ("work uniform","bar uniform","sport","marine gear"):
            self.assertEqual(everyday_jobs(tag,"ordinary",JOBS[tag]), JOBS[tag])
        self.assertEqual(everyday_jobs("casual","equipment",[]), [])

    def test_alternate_requires_exact_identity_and_independent_special_permission(self):
        row = dict(model="civilian", role="Ambient civilian")
        look = dict(key="first",outfit="A",screen="everyday",evidence="match",garments="Dress Shirt 1 | Dress Pants 1")
        candidate = dict(look,tag="business",cue="ordinary",witness="sample",shared_jobs=["Business","Standard"])
        self.assertNotIn("Business",alternate_jobs(row,look,candidate,{("second","A","Business")}))
        self.assertIn("Business",alternate_jobs(row,look,candidate,{("first","A","Business")}))
        for change in ({"key":"second"},{"outfit":"B"},{"witness":""},{"tag":"evening"}):
            with self.assertRaises(ValueError):
                alternate_jobs(row,look,dict(candidate,**change),set())
        with self.assertRaises(ValueError):
            alternate_jobs(row,dict(look,evidence="table only"),candidate,set())

    def test_strict_cues_use_actual_garments(self):
        def cue(items):
            return strict_cue(dict(garments=items))
        for item in ("Hi-Vis Vest", "Safety Helmet", "Medical Coat", "Work Gloves",
                     "Chemical Gloves", "Disposable Gloves", "Covers Shoes", "Life Vest"):
            self.assertEqual(cue(f"Mini Dress 1 | {item} 2 | Sports Shorts 3"), "equipment")
        for item in ("Duty Shirt", "Work Shorts", "Bow Tie", "Polo T-Shirt", "Sports Watch", "Casual Gloves"):
            self.assertEqual(cue(item+" 12"), "ordinary")
        self.assertEqual(cue("Cocktail Dress 2 | Courts Shoes 3"), "evening")
        self.assertEqual(cue("Sports Shorts 9"), "athletic")
        self.assertEqual(cue("Sun Dress 1 | Sandals Shoes 2"), "summer")

    def test_occupation_does_not_determine_suitability(self):
        for role in ("Retail staff", "Office worker", "Vehicle operator", "Hotel staff"):
            self.assertEqual(classify("Suit Jacket 2 | Dress Shirt 1 | Dress Pants 1",role),"business")
            self.assertNotIn("Business",JOBS[classify("Jeans 1 | Casual Cap 1",role)])

    def test_uniform_overrides_tailoring(self):
        for item in ("Hi-Vis Vest", "Duty Shirt", "Medical Coat", "Life Vest", "Work Gloves", "Bow Tie"):
            tag=classify(f"{item} 2 | Dress Shirt 7 | Dress Pants 2")
            self.assertNotIn("Business",JOBS[tag])
            self.assertNotIn("Nightlife",JOBS[tag])
        flight=classify("Suit Jacket 1 | Tie 2 | Dress Shirt 1",name="airlineattendant")
        self.assertEqual(JOBS[flight],["Airport transfer","Transport connection"])

    def test_pending_roles(self):
        for role,tag,purpose in [("Retail staff","work uniform","Residential commute"),
                                 ("Ambient civilian","sport","Leisure"),
                                 ("Cafe staff","relaxed","Leisure"),
                                 ("Bar staff","evening","Nightlife"),
                                 ("Salon or spa staff","dressy","Shopping")]:
            self.assertEqual(pending_jobs(role,tag),[purpose])
            self.assertIn(purpose,JOBS[tag])
        with self.assertRaises(ValueError):
            pending_jobs("Unknown","evening")

    def test_specific_clothing(self):
        self.assertEqual(classify("Cocktail Dress 1 | Courts Shoes 2"),"evening")
        self.assertEqual(classify("Sports Shorts 1 | Dress Shirt 1"),"sport")
        self.assertEqual(classify("Dress Pants 3 | Polo T-Shirt 1 | Oxford Shoes 1","Bank teller"),"smart")
        self.assertNotIn("Business",JOBS[classify("Blazer Jacket 1 | Jeans 1 | Slippers Shoes 1")])
