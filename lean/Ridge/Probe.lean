import Std
/-! Appendix C. Kernel evaluation of the exact two-row-type arithmetic. -/
namespace Ridge.Probe

abbrev Column := Rat × Rat

def solve (h : List Column) (b : Column) : Column :=
  let a := 1 + (h.map fun z => z.1 * z.1).sum
  let c := (h.map fun z => z.1 * z.2).sum
  let d := 1 + 7 * (h.map fun z => z.2 * z.2).sum
  let det := a*d - 7*c*c
  ((d*b.1-7*c*b.2)/det,(a*b.2-c*b.1)/det)

def dot (x y : Column) := x.1*y.1 + 7*x.2*y.2

def gain (h : List Column) (z : Column) :=
  (dot z (solve h (9,9)))^2 / (1 + dot z (solve h z))

def upper (h : List Column) (z : Column) :=
  (dot z (solve h (9,9)))^2 / (1 + z.1*z.1/(1 + (h.map fun x => x.1*x.1).sum))

def top (f : Column → Rat) (z : Column) (others : List Column) :=
  others.all fun x => decide (f x < f z)

def h0 : List Column := [(1,1)]
def h1 : List Column := [(1,1),(1/4,1/4)]
def good : Column := (1,5/4)
def decoys : List Column := [(0,2),(0,3),(0,4),(0,5),(0,6),(0,7),(0,8)]
def wrong : Column := (0,8)
def hg := good :: h1
def hw := wrong :: h1

set_option maxRecDepth 4096 in
set_option maxHeartbeats 600000 in
theorem stale :
    top (gain h0) (1/4,1/4) [(0,0)] = true ∧
    top (upper h0) (1/4,1/4) [(0,0)] = true ∧
    gain h0 (1/4,1/4) > (1 + gain h0 (1/4,1/4))/1000000000 ∧
    top (gain h1) good decoys = true ∧
    top (upper h1) wrong (good :: decoys.take 6) = true ∧
    gain h1 wrong < upper h1 (0,7) ∧
    top (gain hg) (1,2) [(2,1),(0,0)] = true ∧
    top (gain hw) (2,1) [(1,2),(0,0)] = true ∧
    top (upper hw) (2,1) [(1,2),(0,0)] = true := by
  decide +kernel

end Ridge.Probe
