"""python3 -m unittest discover -s python: the Python answers against vectors.json."""
import json
import os
import unittest

from latch import code_for, format_code, matches, normalize, device_id_of

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(ROOT, "vectors.json")) as f:
    VECTORS = json.load(f)
KEY = bytes.fromhex(VECTORS["key"])


class LatchTest(unittest.TestCase):
    def test_codes(self):
        for device_id, code in VECTORS["codes"]:
            self.assertEqual(format_code(code_for(device_id, KEY)), code, device_id)

    def test_spellings(self):
        for typed, device_id in VECTORS["spellings"]:
            self.assertEqual(code_for(typed, KEY), code_for(device_id, KEY), typed)

    def test_device_ids(self):
        for uid, device_id in VECTORS["deviceIds"]:
            self.assertEqual(device_id_of(uid), device_id, uid)

    def test_matches(self):
        (device_id, code), (other, _) = VECTORS["codes"][:2]
        self.assertTrue(matches(code.lower().replace("-", " "), device_id, KEY))
        self.assertFalse(matches(code, other, KEY))
        self.assertFalse(matches("", device_id, KEY))
        with self.assertRaises(ValueError):
            code_for(device_id, bytes(16))

    def test_normalize(self):
        self.assertEqual(normalize(" t0ef-9pbp "), "T0EF9PBP")
        self.assertEqual(normalize("OIL u"), "011")


if __name__ == "__main__":
    unittest.main()
