"""Reproduce the three-step example with exact rational arithmetic."""
from fractions import Fraction as F


def solve(H, b):
    # Row types have multiplicities 1 and 7. Solve (I + HH') x = b.
    aa = 1 + sum(x*x for x, y in H)
    ab = sum(x*y for x, y in H)
    bb = 1 + 7*sum(y*y for x, y in H)
    det = aa*bb - 7*ab*ab
    return ((bb*b[0] - 7*ab*b[1])/det, (aa*b[1] - ab*b[0])/det)


def dot(x, y):
    return x[0]*y[0] + 7*x[1]*y[1]


def scores(H, pool):
    r = solve(H, (9, 9))
    divisor = 1 + sum(x*x for x, y in H)
    pairs = []
    for z in pool:
        c = dot(z, r)**2
        pairs.append((c/(1 + dot(z, solve(H, z))), c/(1 + z[0]**2/divisor)))
    return tuple(zip(*pairs))


def example():
    pools = [[(F(1, 4),)*2] + [(0, 0)]*7,
             [(1, F(5, 4))] + [(0, i) for i in range(2, 9)],
             [(1, 2), (2, 1)] + [(0, 0)]*6]
    paths = []
    for trial in (True, False):
        H = [(F(1), F(1))]
        path, passes = [], []
        for pool in pools:
            g, u = scores(H, pool)
            order = sorted(range(8), key=u.__getitem__, reverse=True)
            j = order[0] if trial else max(range(8), key=g.__getitem__)
            assert all(isinstance(x, F) for x in g + u)
            assert g[j] > 0 and all(x <= b for x, b in zip(g, u))
            if trial:
                assert u[j] > u[order[1]]
            else:
                assert g.count(g[j]) == 1
            passes.append(g[j] - (1 + g[j])/10**9 > u[order[1]])
            path.append(j)
            H.append(pool[j])
        if trial:
            assert passes[:2] == [True, False]
        paths.append(path)
    assert paths == [[0, 7, 1], [0, 0, 0]]
    print("Exact tentative and dense paths (zero-based):", *paths)


if __name__ == "__main__":
    example()
