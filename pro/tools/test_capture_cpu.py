"""Run with python -I -S tools/test_capture_cpu.py. Only samples this test process."""
import csv
import io
import os
from pathlib import Path
import runpy
import sys
from tempfile import TemporaryDirectory
import unittest

capture = runpy.run_path(str(Path(__file__).with_name("capture_cpu.py")))


class CaptureTests(unittest.TestCase):
    def test_filtered_markers(self):
        log = io.BytesIO(
            b"[INFO] [RdyeMe] [4.1] accepted #1 Economy\r\n"
            b"[INFO] [RdyeMe] [4.2] ride at -555 100\n"
            b"[INFO] [RdyeMe] [4.3] spawn #1 Group rider=2 native=23.9 ms\n"
            b"[INFO] [RdyeMe] [4.5] perf pickup 4.1-4.5 n=10 ms avg/max tick=1/3\n"
            b"[INFO] [RdyeMe] [5.1] driver cancelled #1\n"
            b"[INFO] [RdyeMe] [5.2] signed"
        )
        self.assertEqual(capture["markers"](log),
                         "4.1 accepted #1 | 4.3 spawn #1 Group rider=2 | 4.5 perf pickup | 5.1 driver cancelled #1")
        start = log.tell()
        log.seek(0, 2)
        log.write(b" out\n")
        log.seek(start)
        self.assertEqual(capture["markers"](log), "5.2 signed out")
        self.assertEqual(capture["markers"](log), "")

    @unittest.skipUnless(sys.platform == "win32", "Windows counters")
    def test_local_sample(self):
        with TemporaryDirectory() as folder:
            output = Path(folder) / "sample.csv"
            log = io.BytesIO(b"[RdyeMe] [1.0] signed out\n")
            capture["record"](os.getpid(), log, 1, output)
            with output.open(newline="") as stream:
                rows = list(csv.DictReader(stream))
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["events_observed"], "")
            for field in ("whole_pc_pct", "process_pct"):
                self.assertTrue(0 <= float(rows[0][field]) <= 100)
            with self.assertRaises(FileExistsError):
                capture["record"](os.getpid(), log, 1, output)


if __name__ == "__main__":
    unittest.main()
