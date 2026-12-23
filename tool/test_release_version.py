import unittest

from release_version import decide

LOG = "## 1.1\n- Baru\n\n## 1.0\n- Awal\n"


class DecideTest(unittest.TestCase):
    def test_first_release(self):
        self.assertEqual(decide(LOG, [], False, []), ("1.1", ["Baru"], True))

    def test_changelog_bump(self):
        self.assertEqual(decide(LOG, ["1.0"], True, ["x"]), ("1.1", ["Baru"], True))

    def test_nothing_changed(self):
        self.assertEqual(decide(LOG, ["1.0", "1.1"], False, []), ("1.1", ["Baru"], False))

    def test_auto_bump(self):
        self.assertEqual(decide(LOG, ["1.9", "1.10"], True, ["Perbaiki X"]), ("1.11", ["Perbaiki X"], True))


if __name__ == "__main__":
    unittest.main()
