"""Tests for files/bin/autoperf's config parsing and boost/drop decisions."""
import importlib.machinery
import importlib.util
import sys
import unittest
from pathlib import Path

PATH = Path(__file__).resolve().parent.parent / "files" / "bin" / "autoperf"
loader = importlib.machinery.SourceFileLoader("autoperf", str(PATH))
spec = importlib.util.spec_from_loader("autoperf", loader)
ap = importlib.util.module_from_spec(spec)
sys.modules["autoperf"] = ap  # dataclasses resolve annotations through it
loader.exec_module(ap)


def cfg(**kw):
    c = dict(ap.DEFAULTS)
    c.update(kw)
    return c


class ParseConfig(unittest.TestCase):
    def test_defaults(self):
        self.assertEqual(ap.parse_config(""), ap.DEFAULTS)

    def test_omarchy_file(self):
        text = "# x\nenabled=true\nboost_from=balanced\nup=60\nup_samples=2\nidle=10\nidle_secs=10\ndrop_to=previous\nac_only=false\ninterval=1\n"
        c = ap.parse_config(text)
        self.assertEqual(c["boost_from"], "balanced")
        self.assertFalse(c["ac_only"])
        self.assertEqual(c["up"], 60)

    def test_clamps_and_rejects(self):
        c = ap.parse_config("up=500\nidle=abc\nboost_from=turbo\ninterval=0\n")
        self.assertEqual(c["up"], 100)
        self.assertEqual(c["idle"], 10)
        self.assertEqual(c["boost_from"], "balanced")
        self.assertEqual(c["interval"], 1)

    def test_idle_below_up(self):
        self.assertEqual(ap.parse_config("up=30\nidle=40\n")["idle"], 29)


class Decide(unittest.TestCase):
    def test_boosts_after_samples_then_drops_after_idle(self):
        c, s = cfg(), ap.State()
        self.assertIsNone(ap.decide(c, s, 80, "balanced", True, 0))
        self.assertEqual(ap.decide(c, s, 80, "balanced", True, 1), "performance")
        self.assertIsNone(ap.decide(c, s, 5, "performance", True, 2))
        self.assertIsNone(ap.decide(c, s, 5, "performance", True, 11))
        self.assertEqual(ap.decide(c, s, 5, "performance", True, 12), "balanced")

    def test_busy_streak_resets(self):
        c, s = cfg(up_samples=3), ap.State()
        ap.decide(c, s, 80, "balanced", True, 0)
        ap.decide(c, s, 20, "balanced", True, 1)
        ap.decide(c, s, 80, "balanced", True, 2)
        self.assertIsNone(ap.decide(c, s, 80, "balanced", True, 3))

    def test_only_from_allowed_profiles(self):
        s = ap.State()
        for _ in range(3):
            self.assertIsNone(ap.decide(cfg(), s, 90, "power-saver", True, 0))
        s = ap.State()
        ap.decide(cfg(boost_from="both"), s, 90, "power-saver", True, 0)
        self.assertEqual(ap.decide(cfg(boost_from="both"), s, 90, "power-saver", True, 1), "performance")

    def test_ac_only(self):
        c, s = cfg(ac_only=True), ap.State()
        ap.decide(c, s, 90, "balanced", False, 0)
        self.assertIsNone(ap.decide(c, s, 90, "balanced", False, 1))
        ap.decide(c, s, 90, "balanced", True, 2)
        self.assertEqual(ap.decide(c, s, 90, "balanced", True, 3), "performance")
        self.assertEqual(ap.decide(c, s, 90, "performance", False, 4), "balanced")

    def test_manual_change_releases(self):
        c, s = cfg(), ap.State()
        ap.decide(c, s, 90, "balanced", True, 0)
        ap.decide(c, s, 90, "balanced", True, 1)
        self.assertIsNone(ap.decide(c, s, 5, "power-saver", True, 30))
        self.assertIsNone(s.boosted_from)

    def test_drop_to_fixed_profile(self):
        c, s = cfg(drop_to="power-saver", idle_secs=1), ap.State()
        ap.decide(c, s, 90, "balanced", True, 0)
        ap.decide(c, s, 90, "balanced", True, 1)
        ap.decide(c, s, 1, "performance", True, 2)
        self.assertEqual(ap.decide(c, s, 1, "performance", True, 3), "power-saver")

    def test_disabled(self):
        s = ap.State()
        for t in range(5):
            self.assertIsNone(ap.decide(cfg(enabled=False), s, 99, "balanced", True, t))


if __name__ == "__main__":
    unittest.main()
