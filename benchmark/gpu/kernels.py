"""Eight-step ridge selection in eager PyTorch. All scores use binary64."""
import time
import torch as t


def factor(H, info):
    A = H.T @ H + t.eye(H.shape[1], dtype=H.dtype, device=H.device)
    L, flag = t.linalg.cholesky_ex(A, check_errors=False)
    info.append(flag)
    return L


def fit(H, y, info):
    L = factor(H, info)
    beta = t.cholesky_solve((H.T @ y)[:, None], L).flatten()
    return L, beta, y - H @ beta


def extend(H, L, z, pivots):
    # Border the old lower factor by a row and one positive diagonal.
    u = t.linalg.solve_triangular(L, H.T @ z, upper=False)
    d = 1 + z.square().sum() - u.square().sum()
    pivots.append(d.reshape(1))
    upper = t.cat((L, t.zeros_like(u)), 1)
    bottom = t.cat((u.T, d.sqrt().reshape(1, 1)), 1)
    return t.cat((upper, bottom)), u, d


def projected(L, G):
    return t.linalg.solve_triangular(L, G.T, upper=False).square().sum(0)


def choose(mode, Z, H, r, L, S, pivots, ranks=None):
    c2 = (Z @ r).square()
    d = 1 + Z.square().sum(1)

    def score(corr, norm, cross):
        den = norm - projected(L, cross)
        pivots.append(den)
        return corr / den

    if mode == "full":
        gains = score(c2, d, Z @ H)
        live = len(Z)
    elif mode == "top8":
        idx = t.argsort(c2 / d, descending=True, stable=True)[:8]
        gains = t.full_like(d, -t.inf)
        gains[idx] = score(c2[idx], d[idx], Z[idx] @ H)
        live = 8
    elif mode == "reuse":
        q = len(H) // 8
        P = Z[:, :q]
        G = P @ H[:q]
        bound = (1 + P.square().sum(1) - projected(S, G)).clamp(min=1)
        pivots.append(bound)
        pilots = (c2 / bound).topk(4).indices
        gains = t.full_like(d, -t.inf)

        def finish(ids):
            cross = G[ids] + Z[ids, q:] @ H[q:]
            gains[ids] = score(c2[ids], d[ids], cross)

        finish(pilots)
        best = gains.max()
        keep = c2 >= (best - 1e-9 * (1 + best.abs())).clamp(min=0) * bound
        keep[pilots] = False
        more = t.nonzero(keep).flatten()
        live = 4 + more.numel()
        if more.numel() > len(Z) // 2:
            gains = score(c2, d, G + Z[:, q:] @ H[q:])
        elif more.numel():
            finish(more)
    else:
        raise ValueError(mode)
    index = gains.argmax().reshape(1)
    if ranks is not None:
        # Separate, untimed full-path diagnostic. Smaller indices win ties.
        order = t.argsort(c2 / d, descending=True, stable=True)
        ranks.append(int((order == index).nonzero().item()) + 1)
    return index, live


def clock(device):
    if device.type == "cuda":
        t.cuda.synchronize(device)
    return time.perf_counter_ns()


def validate(info, pivots, beta, residual):
    if t.stack(info).any().item():
        raise ArithmeticError("Cholesky factorization failed")
    vals = t.cat(pivots)
    if not (t.isfinite(vals) & (vals > 0)).all().item():
        raise ArithmeticError("nonpositive or nonfinite denominator, bound or pivot")
    if not t.isfinite(t.cat((beta, residual))).all().item():
        raise ArithmeticError("nonfinite final fit")


def scan(inputs, policy, mode, ranks=None):
    X, y, H, W, b = (inputs[k] for k in ("X", "y", "H", "W", "b"))
    info, pivots, indices, sizes = [], [], [], []
    q = len(H) // 8
    incremental = policy == "incremental"
    if policy not in ("incremental", "rebuild") or (ranks is not None and mode != "full"):
        raise ValueError((policy, mode))
    start = clock(X.device)
    L, beta, r = fit(H, y, info)
    S = factor(H[:q], info) if mode == "reuse" else None
    for step, (a, bias) in enumerate(zip(W, b)):
        Z = (a.T @ X.T + bias[:, None]).relu()
        index, live = choose(mode, Z, H, r, L, S, pivots, ranks)
        indices.append(index)
        sizes.append(live)
        z = Z.index_select(0, index).T
        prefix_needed = mode == "reuse" and step + 1 < len(W)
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
