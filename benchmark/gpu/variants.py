"""Appendix B. Fixed widths and two non-deployable compaction controls."""
import torch as t
from kernels import clock, fit, factor, projected, extend, validate


class Control:
    def __init__(self, name, storage):
        self.name = name
        self.storage = storage
        self.masks = []
        self.margins = []
        self.cap = int(name[1:]) if name.startswith("k") else None

    def compact(self, mask):
        if self.name == "record":
            more = t.nonzero(mask).flatten()
            self.storage.append((more, mask.clone()))
            return more
        more, _ = self.storage[len(self.masks)]
        self.masks.append(mask)
        if self.name == "forced" and mask.is_cuda:
            t.cuda.synchronize(mask.device)
        return more

    def check(self):
        if self.name in ("oracle", "forced"):
            expected = t.stack([mask for _, mask in self.storage])
            if len(self.masks) != 8 or not t.equal(t.stack(self.masks), expected):
                raise ArithmeticError("preloaded indices no longer apply")

    def choose(self, Z, H, r, L, S, pivots):
        c2 = (Z @ r).square()
        d = 1 + Z.square().sum(1)

        def score(corr, norm, cross):
            den = norm - projected(L, cross)
            pivots.append(den)
            return corr / den

        q = len(H) // 8
        P = Z[:, :q]
        G = P @ H[:q]
        bound = (1 + P.square().sum(1) - projected(S, G)).clamp(min=1)
        pivots.append(bound)
        if self.cap is not None:
            vals, order = (c2 / bound).topk(self.cap + 1)
            ids = order[:-1]
            gains = t.full_like(d, -t.inf)
            cross = G.index_select(0, ids) + Z.index_select(0, ids)[:, q:] @ H[q:]
            gains.index_copy_(0, ids, score(c2.index_select(0, ids), d.index_select(0, ids), cross))
            best = gains.max()
            self.margins.append(best - 1e-9 * (1 + best.abs()) - vals[-1])
            live = self.cap
        else:
            pilots = (c2 / bound).topk(4).indices
            gains = t.full_like(d, -t.inf)

            def finish(ids):
                cross = G[ids] + Z[ids, q:] @ H[q:]
                gains[ids] = score(c2[ids], d[ids], cross)

            finish(pilots)
            best = gains.max()
            keep = c2 >= (best - 1e-9 * (1 + best.abs())).clamp(min=0) * bound
            keep[pilots] = False
            more = self.compact(keep)
            live = 4 + more.numel()
            if more.numel() > len(Z) // 2:
                gains = score(c2, d, G + Z[:, q:] @ H[q:])
            elif more.numel():
                finish(more)
        return gains.argmax().reshape(1), live


# Same update schedule as kernels.scan, with an explicit selector.
def scan_variant(inputs, policy, control):
    X, y, H, W, b = (inputs[k] for k in ("X", "y", "H", "W", "b"))
    info, pivots, indices, sizes = [], [], [], []
    q = len(H) // 8
    incremental = policy == "incremental"
    if policy not in ("incremental", "rebuild"):
        raise ValueError(policy)
    start = clock(X.device)
    L, beta, r = fit(H, y, info)
    S = factor(H[:q], info)
    for step, (a, bias) in enumerate(zip(W, b)):
        Z = (a.T @ X.T + bias[:, None]).relu()
        index, live = control.choose(Z, H, r, L, S, pivots)
        indices.append(index)
        sizes.append(live)
        z = Z.index_select(0, index).T
        prefix_needed = step + 1 < len(W)
        if incremental:
            L, u, d = extend(H, L, z, pivots)
            v = (r @ z) / d
            shift = t.linalg.solve_triangular(L[:-1, :-1].T, u, upper=True)
            beta = t.cat((beta - v * shift.flatten(), v))
            if prefix_needed:
                S = extend(H[:q], S, z[:q], pivots)[0]
        H = t.cat((H, z), 1)
        if incremental:
            r = y - H @ beta
        else:
            L, beta, r = fit(H, y, info)
            if prefix_needed:
                S = factor(H[:q], info)
    ms = (clock(X.device) - start) / 1e6
    validate(info, pivots, beta, r)
    return t.cat(indices).tolist(), sizes, beta, ms
