"""Appendix C. Recovery for fixed shortlists on explicit candidate pools."""
import math
import torch as t
import kernels as K
from variants import Control
import screen


def activation(a, i):
    return (a["W"][i].T @ a["X"].T + a["b"][i, :, None]).relu()


def update(state, z, y, policy, info, pivots):
    H, L, beta, r = state
    extended = t.cat((H, z), 1)
    if policy == "rebuild":
        return (extended, *K.fit(extended, y, info))
    L2, u, d = K.extend(H, L, z, pivots)
    v = (r @ z) / d
    shift = t.linalg.solve_triangular(L2[:-1, :-1].T, u, upper=True)
    beta = t.cat((beta - v * shift.flatten(), v))
    return extended, L2, beta, y - extended @ beta


def dense(Z, state, pivots):
    H, L, _, r = state
    return K.choose("full", Z, H, r, L, None, pivots)[0]


def reject_invalid(values):
    if not all(math.isfinite(v) for v in values):
        raise ArithmeticError("untrusted margin")


def attempt(a, policy, width, method, audit):
    """Work on fresh tensors. No slice of a retained state is ever overwritten."""
    info, pivots, ids, saved = [], [], [], []
    ctrl = Control(f"k{width}", [])
    H, y, n = a["H"], a["y"], len(a["W"])
    q = len(H) // 8
    state = (H, *K.fit(H, y, info))
    S = K.factor(H[:q], info)
    cut = n
    for i in range(n):
        Z = activation(a, i)
        if i < cut:
            H, L, _, r = state
            if method != "online":
                saved.append(state)
            j = ctrl.choose(Z, H, r, L, S, pivots)[0]
            if method == "online":
                margin = ctrl.margins[-1].item()
                reject_invalid([margin])
                if margin <= 0:
                    cut = i
                    j = dense(Z, state, pivots)
        else:
            j = dense(Z, state, pivots)
        ids.append(j)
        z = Z.index_select(0, j).T
        state = update(state, z, y, policy, info, pivots)
        if i + 1 < cut:
            if policy == "incremental":
                S = K.extend(H[:q], S, z[:q], pivots)[0]
            else:
                S = K.factor(state[0][:q], info)
        if audit is not None:
            audit["states"].append(state)
    K.validate(info, pivots, *state[2:])
    rescored = []
    if method != "online":
        margins = t.stack(ctrl.margins).tolist()
        reject_invalid(margins)
        bad = [i for i, v in enumerate(margins) if v <= 0]
        if audit is not None:
            audit.update(tentative=t.cat(ids).tolist(), margins=margins)
        if bad:
            cut = bad[0]
            if method == "recheck":
                # Check on each speculative predecessor. Only trust the
                # results through the first different winner.
                rescored = bad
                tests = [dense(activation(a, i), saved[i], pivots) != ids[i]
                         for i in bad]
                cut = next((i for i, differs in zip(bad, t.cat(tests).tolist())
                            if differs), n)
            if cut < n:
                state = saved[cut]
                if not t.isfinite(t.cat([x.flatten() for x in state])).all().item():
                    raise ArithmeticError("invalid checkpoint")
                del ids[cut:]
                if audit is not None:
                    del audit["states"][cut:]
                for i in range(cut, n):
                    Z = activation(a, i)
                    j = dense(Z, state, pivots)
                    ids.append(j)
                    state = update(state, Z.index_select(0, j).T, y, policy, info, pivots)
                    if audit is not None:
                        audit["states"].append(state)
            # Include all extra denominators even when no winner changed.
            K.validate(info, pivots, *state[2:])
    return t.cat(ids).tolist(), state[2], cut, len(rescored), False


def recover(a, policy, width, method, *, audit=None, trusted=True):
    if policy not in ("rebuild", "incremental") or method not in ("suffix", "recheck", "online"):
        raise ValueError((policy, method))
    if not 0 < width < a["W"].shape[-1] or not len(a["W"]):
        raise ValueError("need a proper shortlist and at least one step")
    if audit is not None:
        audit.clear()
        audit["states"] = []
    if trusted:
        try:
            return attempt(a, policy, width, method, audit)
        except ArithmeticError:
            pass
    # Unlocalized arithmetic failure or explicit invalidation. Drop all
    # speculative state. Never suppress a failure of the cold reference run.
    if audit is not None:
        audit.clear()
    ids, _, beta, _ = K.scan(a, policy, "full")
    return ids, beta, 0, 0, True


def timed(a, policy, width, method):
    """The outer clock charges every fit, decision, recovery and index copy."""
    device = a["X"].device
    start = K.clock(device)
    if method == "full":
        ids, _, beta, _ = K.scan(a, policy, "full")
        result = ids, beta, len(ids), 0, False
    elif method == "whole":
        # Preserve the Table 8 branch and its synchronization. Do not charge
        # the optional trace export in screen.timed to either baseline.
        ctrl = Control(f"k{width}", [])
        try:
            ids, _, beta, _ = screen.scan_variant(a, policy, ctrl)
            margins = t.stack(ctrl.margins)
            restart = not (t.isfinite(margins) & (margins > 0)).all().item()
        except ArithmeticError:
            restart = True
        if restart:
            ids, _, beta, _ = K.scan(a, policy, "full")
        result = ids, beta, 0 if restart else len(ids), 0, False
    else:
        result = recover(a, policy, width, method)
    return result, (K.clock(device) - start) / 1e6
