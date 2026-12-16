import Mathlib.Data.Real.Basic
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.NormNum
import Mathlib.Algebra.BigOperators.Ring.Finset

/-! The normalized rows of Table 3. The observed outputs have already fixed
the bias and the first weight. Tags can be arbitrary numbers in [0,1]. -/

noncomputable section
namespace Ridge
open Finset

def relu (x : ℝ) := max x 0
lemma relu_nn (x : ℝ) : 0 ≤ relu x := le_max_right _ _
lemma le_relu (x : ℝ) : x ≤ relu x := le_max_left _ _
lemma relu_off {x : ℝ} (h : x ≤ 0) : relu x = 0 := max_eq_right h
lemma relu_on {x : ℝ} (h : 0 ≤ x) : relu x = x := max_eq_left h

theorem normalize {β u : ℝ} (h : relu β = 1) (g : relu (β + u) = 2) :
    β = 1 ∧ u = 1 := by
  have hb : 0 ≤ β := by
    by_contra! e
    rw [relu_off e.le] at h
    norm_num at h
  have hu : 0 ≤ β + u := by
    by_contra! e
    rw [relu_off e.le] at g
    norm_num at g
  rw [relu_on hb] at h
  rw [relu_on hu] at g
  exact ⟨h, by linarith⟩

structure Tag where
  v : ℝ
  lo : 0 ≤ v
  hi : v ≤ 1

lemma Tag.bound (t : Tag) (e : ℝ) : -|e| ≤ t.v * e ∧ t.v * e ≤ |e| := by
  exact abs_le.mp (by rw [abs_mul, abs_of_nonneg t.lo]
                      exact mul_le_of_le_one_left (abs_nonneg e) t.hi)

structure Pair (α : Type) where
  x : α
  y : α

structure Four (α : Type) where
  x : α
  y : α
  z : α
  w : α

def Pair.tot (p : Pair ℝ) := p.x + p.y
def Pair.err (p : Pair ℝ) (v : ℝ) := (p.x-v)^2 + (p.y-v)^2
def Four.wt (p : Four ℝ) := 3*p.x + p.y + p.z + p.w
def Four.err (p : Four ℝ) (v : ℝ) :=
  (p.x-v)^2 + (p.y-v)^2 + (p.z-v)^2 + (p.w-v)^2
lemma Pair.nn (p : Pair ℝ) (v : ℝ) : 0 ≤ p.err v := by unfold err; positivity
lemma Four.nn (p : Four ℝ) (v : ℝ) : 0 ≤ p.err v := by unfold err; positivity

variable {k m M : ℕ}

structure Lit (t : Fin k) where
  idx : Fin k
  fresh : idx ≠ t
  pos : Bool

structure Clause (t : Fin k) where
  l : Lit t
  r : Lit t
  s : Lit t

variable {t : Fin k}
def Lit.val (l : Lit t) (u : Fin k → ℝ) := if l.pos then u l.idx else -u l.idx
def Lit.trueAt (l : Lit t) (b : Fin k → Bool) := b l.idx = l.pos
def Clause.holds (c : Clause t) (b : Fin k → Bool) :=
  c.l.trueAt b ∨ c.r.trueAt b ∨ c.s.trueAt b
def Clause.pre (c : Clause t) (u : Fin k → ℝ) :=
  u t - 2 - c.l.val u - c.r.val u - c.s.val u
abbrev Formula (t : Fin k) (m : ℕ) := Fin m → Clause t
def Sat (F : Formula t m) := ∃ b, ∀ i, (F i).holds b

structure Tags (k m M : ℕ) where
  box : Fin k → Pair Tag
  cl : Fin m → Tag
  val : Fin k → Pair Tag
  sw : Fin M → Four Tag

structure Weights (k : ℕ) where
  u : Fin k → ℝ
  a : ℝ
  e : ℝ
  f : Pair ℝ

def box (u e : ℝ) (b : Pair Tag) : Pair ℝ :=
  ⟨relu (u-1+b.x.v*e), relu (-u-1+b.y.v*e)⟩
def vals (q u e : ℝ) (b : Pair Tag) : Pair ℝ :=
  ⟨relu ((1+u)*q+b.x.v*e), relu ((1-u)*q+b.y.v*e)⟩
def sw (u a e : ℝ) (b : Four Tag) : Four ℝ :=
  ⟨relu ((3-u)/2+a+b.x.v*e), relu ((1+u)/2+a+b.y.v*e),
   relu ((1+u)/2+a+b.z.v*e), relu ((1+u)/2+a+b.w.v*e)⟩
def aux (a e : ℝ) : Four ℝ := ⟨relu a, relu (-a), relu e, relu (-e)⟩
def freed (p : Pair ℝ) : Pair ℝ := ⟨relu p.x, relu p.y⟩

def q (k : ℕ) : ℝ := 1 / (k : ℝ)
def n (M : ℕ) : ℝ := 5 * (M : ℝ)
def tau (M : ℕ) : ℝ := 1 / (10000 * n M ^ 4)
def eta (M : ℕ) : ℝ := tau M / 1000
def eps (M : ℕ) : ℝ := n M * tau M
def c (M : ℕ) : ℝ := (2 + 6 * (M : ℝ)) / (8 * n M) + 7 * tau M / 40
def target (k M : ℕ) : ℝ := 4 * q k + 4 * (M : ℝ) + tau M ^ 2

structure Size (k m M : ℕ) : Prop where
  hk : 2 ≤ k
  rows : M = 8 + 4*k + m
  big : 48 ≤ M

/-- The tail, with the two exact entries 1,2 implicit. -/
structure Tail (k m M : ℕ) where
  aux : Four ℝ
  free : Pair ℝ
  box : Fin k → Pair ℝ
  cl : Fin m → ℝ
  val : Fin k → Pair ℝ
  sw : Fin M → Four ℝ

def realize (F : Formula t m) (T : Tags k m M) (w : Weights k) : Tail k m M :=
  ⟨aux w.a w.e, freed w.f, fun i => box (w.u i) w.e (T.box i),
    fun i => relu ((F i).pre w.u + (T.cl i).v*w.e),
    fun i => vals (q k) (w.u i) w.e (T.val i),
    fun i => sw (w.u t) w.a w.e (T.sw i)⟩

namespace Tail
variable (z : Tail k m M)
def viol := (∑ i, (z.box i).tot) + ∑ j, z.cl j
def inner := (z.aux.x + z.aux.y + z.aux.z + z.aux.w)/2 + z.free.tot/8 +
  (z.viol + (∑ i, (z.val i).tot) + ∑ i, (z.sw i).wt) / (8*n M)
def misc (b h : ℝ) :=
  (z.aux.x-(b+h))^2 + (z.aux.y-b)^2 + (z.aux.z-b)^2 + (z.aux.w-b)^2 +
  z.free.err b + (∑ i, (z.box i).err b) + ∑ j, (z.cl j - b)^2
def energy := z.misc 0 0 + (∑ i, (z.val i).err 0) + ∑ i, (z.sw i).err 0
def agrees (r : ℝ) := |z.inner - c M| ≤ r ∧ |z.energy - target k M| ≤ r

/-- Variational denominator at arbitrary trial coefficients b,h. -/
def cost (b h : ℝ) :=
  1 + b^2 + h^2 + (1-b)^2 + (2-b)^2 + z.misc b h +
  (∑ i, (z.val i).err b) + ∑ i, (z.sw i).err (b+h)

def gain (b h : ℝ) := (1 - c M + z.inner)^2 / z.cost b h

lemma cost_lb (b h : ℝ) : 1 + ∑ i, (z.sw i).err (b+h) ≤ z.cost b h := by
  have hb := Finset.sum_nonneg (s := Finset.univ) (fun i _ => (z.box i).nn b)
  have hc := Finset.sum_nonneg (s := Finset.univ) (fun i _ => sq_nonneg (z.cl i - b))
  have hv := Finset.sum_nonneg (s := Finset.univ) (fun i _ => (z.val i).nn b)
  unfold cost misc
  linarith only [hb,hc,hv,z.free.nn b,sq_nonneg b,sq_nonneg h,sq_nonneg (1-b),
    sq_nonneg (2-b),sq_nonneg (z.aux.x-(b+h)),sq_nonneg (z.aux.y-b),
    sq_nonneg (z.aux.z-b),sq_nonneg (z.aux.w-b)]

lemma cost_pos (b h : ℝ) : 0 < z.cost b h := by
  have h0 := Finset.sum_nonneg (s := Finset.univ) (fun i _ => (z.sw i).nn (b+h))
  linarith only [z.cost_lb b h, h0]
end Tail
end Ridge
