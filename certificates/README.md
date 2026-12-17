# Certifying the selected index

[Paper, Sections 12–15](../output/pdf/ridge-gains.pdf) · [Executable Lean test](../lean/Ridge/BoxCheck.lean) · [Two-row theorem](../lean/Ridge/Close.lean) · [Audit log](evidence/check.txt)

A double-precision solver can propose an answer without being trusted to resolve a near tie. A proposed winner comes with coefficients that exhibit its loss. Each rival comes with a vector giving a lower bound on the loss of **every** possible refit. If the bounds separate, the winner is certified. At an exact tie, the lower original index wins.

## Run from the repository root

Python 3.10 or newer suffices for these commands. They use only the standard library.

```sh
python -B certificates/example.py
python -B certificates/stability.py
python -B certificates/audit.py
python -B certificates/packet.py certificates/evidence/close.txt
```

For an interactive calculation, start Python in the `certificates` directory.

```python
from fractions import Fraction as Q
from checker import Problem
from propose import select
from packet import packet
from stability import Stability

P = Problem([[1], [1]], [2, 1], [[1, 0], [1, Q(1, 2**55)]], penalty=1)
cert, counts = select(P)
assert cert.j == 1 and P.accepts(cert)
with open("case.ridge", "w", encoding="ascii") as out:
    print(packet(P, cert), file=out)
A = Stability(P)
assert A.check(1, Q(1, 4)-Q(1, 10**16)).strict
assert A.check(1, Q(1, 4)).shift == (Q(1, 4), -Q(1, 4))
```

The input matrix H has one row per sample. Each row of Z is a complete candidate. The penalty is positive and applies to every output coefficient, including an intercept. Python floats denote their stored binary values. Supply an integer or a Fraction for an exact rational specification. Candidate indices start at zero.

## Check independently in Lean

With the dependencies in [the Lean instructions](../lean/README.md), run from `lean` after building the library.

```sh
lake env lean -j1 --run CheckPacket.lean ../certificates/evidence/close.txt
lake env lean -j1 --run CheckPacket.lean ../certificates/evidence/accepted.txt
lake env lean -j1 --run CheckPacket.lean ../certificates/evidence/rejected.txt
```

The last command deliberately returns exit status 1 with 18 rejections. The serial proof replay checks the positive and negative sets automatically. To test a locally generated certificate, substitute the path to `case.ridge`.

A packet is one ASCII line. The first four fields are natural numbers N, p, m and winner j. All other fields are fractions with a signed numerator and positive denominator. The order is penalty, new coefficient, label radius, H (N by p), y (N), Z (m by N), old coefficients (p), dual vectors (m by N) and activation radii (m). Matrices are row-major. The winner's dual vector is unused. A packet contains all the data. Keep it private when the data require it.

Independently confirm that the packet represents the intended inputs. The proof of [box_sound](../lean/Ridge/BoxCheck.lean) covers decoded rational data and arbitrary real perturbations in the specified boxes. The parser, Python, Lean compiler and hardware are outside this theorem. The two-row examples also have direct kernel proofs.

## Interpreting the answers

* [propose.py](propose.py) uses floating-point fits, prefix corrections and selective rational recovery. The final [Python check](checker.py) recomputes every comparison using integers and fractions. Full dual checks can be expensive. Setting `exact=False` raises an exception on unresolved cases. Solver failure is never a reason to accept an index.
* `P.accepts(cert, radius, activation)` uses a uniform label radius and a radius per candidate, applied separately to each entry. H and the penalty stay fixed. A rejection means the supplied evidence falls short. With fixed candidate columns, `P.label_radius(cert)` searches a dyadic grid up to one for the same witnesses.
* [stability.py](stability.py) reoptimizes after label changes with fixed candidate columns. It checks **strict** leadership. A negative result includes a perturbation where the challenger ties or wins. A tie can preserve the selected index. Exact auxiliary fits and the rational ratio search can cost much more than selection.
* The ratio method uses the finite fractional-programming iteration in Section 14. The proof checks the resulting linear inequalities and attainment. It does not certify the implementation of the search. The audit independently checks 240 decisions against vertex enumeration with a separate check for a zero of the incumbent response.

## Reproduce Table 6

Use the optional packages and archives in the [benchmark protocol](../benchmark/PROTOCOL.md). The optional packet file must be new and is excluded from Git. From the repository root, run

```sh
python -B certificates/uci.py benchmark/data --packets local-uci.ridge
cd lean
lake env lean -j1 --run CheckPacket.lean ../local-uci.ridge
```

Four seeds per source (60–63) use the protocol's splits capped at 96 training rows. Standardization uses those rows. Each design consists of an intercept and the standardized input features. Each pool has 16 fresh ReLUs from seed 98000 plus the split seed. The reference selector uses the first 12 rows for the initial dual correction. We recompute the exact positive part from the stored standardized inputs and sampled binary weights and bias. The largest absolute discrepancy in each column sets its activation radius. Labels may simultaneously change by $2^{-20}$ in standardized units. Errors before standardization or in H are excluded.

[Archived measurements](evidence/uci.csv) and [Lean outcomes](evidence/uci-lean.txt) cover 16 one-step checks. The log is a record of local runs. Rechecking the real-data claims requires regenerating the packets. The release includes no raw training rows. The reported label-only grid radii are rounded for display. Timings cover selection and its nominal Python verification or a loop of direct binary64 refits, respectively. Data setup, optional perturbation analysis, packet serialization and Lean execution were excluded. These are single timings on the same CPU and are separate from Table 5.

Sections 12–14 cite the prior work on primal–dual bounds, safe screening, dictionary perturbations and fractional programming. The release applies these tools to the finite ridge decision and records what the proof checker establishes.
