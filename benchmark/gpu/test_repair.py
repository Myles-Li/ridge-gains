"""Appendix C probes. Run on CPU by default, or pass --cuda."""
import sys
import unittest
from unittest.mock import patch
import torch as t

import kernels as K
import repair

DEVICE = "cuda" if "--cuda" in sys.argv else "cpu"
if "--cuda" in sys.argv:
    sys.argv.remove("--cuda")


def arrays(Z, y):
    opts = dict(device=DEVICE, dtype=t.float64)
    n, m = len(y), len(Z[0])
    return dict(H=t.ones(n, 1, **opts), X=t.eye(n, **opts),
                W=t.tensor(Z, **opts).transpose(1, 2).contiguous(),
                b=t.zeros(len(Z), m, **opts), y=t.tensor(y, **opts))


def adversary():
    # One safe choice. Then seven large decoys. At the final step the
    # relative scores of the two substantive columns reverse after repair.
    zero = [0]*8
    return arrays([[[0.25]*8] + [zero]*7,
                   [[1]+[1.25]*7] + [[0]+[i]*7 for i in range(2, 9)],
                   [[1]+[2]*7, [2]+[1]*7] + [zero]*6], [9]*8)


POLICIES = ("incremental", "rebuild")
METHODS = ("suffix", "online", "recheck")


class TestRepair(unittest.TestCase):
    def test_stale_suffix(self):
        a = adversary()
        for policy in POLICIES:
            ref = K.scan(a, policy, "full")
            self.assertEqual(ref[0], [0, 0, 0])
            for method in METHODS:
                audit = {}
                ids, beta, cut, _, cold = repair.recover(a, policy, 1, method, audit=audit)
                self.assertEqual((ids, cut, cold), (ref[0], 1, False))
                if method != "online":
                    self.assertEqual(audit["tentative"], [0, 7, 1])
                self.assertTrue(t.equal(beta, ref[2]))
                for j, state in enumerate(audit["states"], 1):
                    part = dict(a, W=a["W"][:j], b=a["b"][:j])
                    self.assertTrue(t.equal(state[2], K.scan(part, policy, "full")[2]))

    def test_equal_bounds(self):
        a = arrays([[[1]*8]*8]*3, [0]*8)
        for policy in POLICIES:
            for method in METHODS:
                ids, _, _, _, cold = repair.recover(a, policy, 2, method)
                self.assertEqual((ids, cold), ([0]*3, False))

    def test_close(self):
        a = arrays([[[1, 0], [1, 2**-55]]], [2, 1])
        for policy in POLICIES:
            for method in METHODS:
                ids, _, _, _, _ = repair.recover(a, policy, 1, method)
                self.assertEqual(ids, [0])  # exact winner is 1

    def test_arithmetic_and_untrusted(self):
        a = adversary()
        for policy in POLICIES:
            for method in METHODS:
                original = repair.Control.choose

                def damaged(ctrl, *args):
                    answer = original(ctrl, *args)
                    if len(ctrl.margins) == 2:
                        ctrl.margins[-1].fill_(float("nan"))
                    return answer

                with patch.object(repair.Control, "choose", damaged):
                    result = repair.recover(a, policy, 1, method)
                    self.assertEqual((result[0], result[2], result[-1]), ([0]*3, 0, True))
                with patch.object(repair, "attempt", side_effect=AssertionError):
                    result = repair.recover(a, policy, 1, method, trusted=False)
                    self.assertEqual((result[0], result[-1]), ([0]*3, True))
                with patch.object(K, "validate", side_effect=ArithmeticError):
                    with self.assertRaises(ArithmeticError):
                        repair.recover(a, policy, 1, method)

    def test_bad_saved_factor(self):
        a = adversary()
        original = repair.update
        calls = []

        def broken(*args):
            state = original(*args)
            calls.append(state)
            if len(calls) == 3:
                # Simulate a nonfinite value in the factor selected for recovery.
                calls[0][1][0, 0] = t.nan
            return state

        for policy in POLICIES:
            for method in ("suffix", "recheck"):
                calls.clear()
                with patch.object(repair, "update", broken):
                    result = repair.recover(a, policy, 1, method)
                    self.assertEqual((result[0], result[-1]), ([0]*3, True))


if __name__ == "__main__":
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    unittest.main()
