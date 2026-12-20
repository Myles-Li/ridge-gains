"""CPU-only PyTorch probes for Appendix B. No observations required."""
import unittest
import torch as t

from screen import timed


def pool(x, y, weights, biases):
    return dict(X=t.tensor(x, dtype=t.float64)[:, None], y=t.tensor(y, dtype=t.float64),
                H=t.ones(len(x), 1, dtype=t.float64),
                W=t.tensor(weights, dtype=t.float64).reshape(1, 1, -1),
                b=t.tensor(biases, dtype=t.float64).reshape(1, -1))


class ShortlistTests(unittest.TestCase):
    def check_restart(self, a, expected, missed):
        for policy in ("rebuild", "incremental"):
            for width in (32, 64, 128):
                with self.subTest(policy=policy, width=width):
                    answer, _, retry, trace = timed(a, policy, f"k{width}", [])
                    self.assertTrue(retry)
                    self.assertEqual(trace["reason"], "margin")
                    self.assertLessEqual(trace["margins"][0], 0)
                    self.assertEqual(answer[0], [expected])
                    if missed:
                        self.assertNotEqual(trace["provisional"], [expected])

    def test_decoys_force_a_real_correction(self):
        # Appendix B.2. The true winner has bound rank 256.
        a = pool([0] + [1]*7, [9]*8, [0.25] + list(range(2, 257)), [1] + [0]*255)
        self.check_restart(a, 0, True)

    def test_equal_bounds_preserve_first_index_after_restart(self):
        # A zero target makes every score and bound zero.
        a = pool([0]*8, [0]*8, [0]*256, [1]*256)
        self.check_restart(a, 0, False)

    def test_close_scores_can_still_fail_after_restart(self):
        # The exact winner is index 1 (Section 15). Full binary64 scoring
        # chooses 0 in the recorded environment, even after a restart.
        a = pool([0, 1], [2, 1], [0]*256, [0]*256)
        # Form the tiny positive value without rounding 1 - 2^-55 to 1.
        a["X"] = t.eye(2, dtype=t.float64)
        a["W"] = t.zeros(1, 2, 256, dtype=t.float64)
        a["W"][0, 0, :] = 1
        a["W"][0, 1, 1] = 2**-55
        self.check_restart(a, 0, False)


if __name__ == "__main__":
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    unittest.main()
