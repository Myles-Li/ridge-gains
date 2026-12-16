"""Reproduce Table 1 with known ReLU weights and illustrate Section 11.

All operations are rational. Only the Python standard library is needed.
"""
from fractions import Fraction as F

# Each row is (i, i^2). Each candidate is (w1, w2, bias).
X = [(i, i*i) for i in range(3)]
Y = (F(10, 3), F(10, 3), F(8, 3))
PARAMETERS = {
    "A": (F(2), -F(1), F(0)),
    "B": (F(13, 10), -F(1, 2), F(0)),
    "C": (-F(11, 10), F(0), F(11, 10)),
}
ORDER = list(PARAMETERS)
BASE = sum(Y) / (len(Y) + 1)  # Unit penalty, also on the intercept.
RESIDUAL = [y - BASE for y in Y]


def activations(w1, w2, bias):
    return [max(F(0), w1*x + w2*x2 + bias) for x, x2 in X]


def dot(a, b):
    return sum(x*y for x, y in zip(a, b, strict=True))


def refit_gain(z):
    """Solve the 2 x 2 normal equations and compare both penalized losses."""
    a, b, d = len(Y) + 1, sum(z), 1 + dot(z, z)
    c, e = sum(Y), dot(z, Y)
    det = a*d - b*b
    intercept = (d*c - b*e) / det
    slope = (a*e - b*c) / det
    before = dot(RESIDUAL, RESIDUAL) + BASE**2
    after = intercept**2 + slope**2 + sum(
        (y - intercept - slope*v)**2 for y, v in zip(Y, z, strict=True)
    )
    return before - after


def upper_bound(z):
    """Keep the full numerator. Drop row 3 only from the denominator fit."""
    prefix = z[:2]
    denominator = 1 + dot(prefix, prefix) - sum(prefix)**2 / (len(prefix) + 1)
    return dot(RESIDUAL, z)**2 / denominator


def key(name, gain):
    return (gain, -ORDER.index(name))  # An earlier feature wins a tie.


def main():
    outputs = {k: activations(*w) for k, w in PARAMETERS.items()}
    best = "C"
    score = refit_gain(outputs[best])
    print(f"Score C first: {score} = {float(score):.3f}")
    skipped = []
    for k in ("A", "B"):
        bound = upper_bound(outputs[k])
        if key(k, bound) <= key(best, score):
            print(f"{k}: upper bound {bound} = {float(bound):.3f}. Skip.")
            skipped.append(k)
            continue
        gain = refit_gain(outputs[k])
        print(f"{k}: upper bound {bound} = {float(bound):.3f}. Refit: {gain} = {float(gain):.3f}.")
        if key(k, gain) > key(best, score):
            best, score = k, gain
    print(f"Screened winner: {best}")

    # Validation is separate from selection. It deliberately scores every column.
    full = {k: refit_gain(z) for k, z in outputs.items()}
    assert full == {"A": F(4, 7), "B": F(100, 151), "C": F(484, 763)}
    assert all(upper_bound(z) >= full[k] for k, z in outputs.items())
    assert skipped == ["A"] and best == max(ORDER, key=lambda k: key(k, full[k]))
    assert score == full[best]
    print("Full enumeration agrees. The skipped candidate A scores 4/7.")


if __name__ == "__main__":
    main()
