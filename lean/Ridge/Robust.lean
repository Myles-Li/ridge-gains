import Ridge.Dual

/-! Label uncertainty. The penalty below is sharp for each *fixed*
primal-dual comparison. It is not asserted to be the distance to a
change of optimal index after reoptimization. -/
noncomputable section
namespace Ridge.Cert
open Finset Ridge.Screen
variable {N p m : ℕ}

def addNoise (y d : Fin N → ℝ) (i : Fin N) := y i + d i
def debit (u b : Fin N → ℝ) (r : ℝ) := ∑ i, (2*r*|b i-u i| + r^2)
def adverse (u b : Fin N → ℝ) (r : ℝ) (i : Fin N) :=
  if 0 ≤ b i-u i then -r else r

variable (H : Fin N → Fin p → ℝ) (y z x : Fin N → ℝ) (l : ℝ)
  (w : Fin p → ℝ) (a : ℝ) (b d : Fin N → ℝ) (r : ℝ)

def slack (H : Fin N → Fin p → ℝ) (y z x : Fin N → ℝ) (l : ℝ)
    (w : Fin p → ℝ) (a : ℝ) (b : Fin N → ℝ) :=
  dual H y x l b - l * loss H y z l w a

theorem expansion :
    slack H (addNoise y d) z x l w a b =
    slack H y z x l w a b - l*(∑ i, ((d i)^2 - 2*d i*(b i-res H y z w a i))) := by
  have he : (∑ i, (2*addNoise y d i*b i - (b i)^2)) -
      (∑ i, (addNoise y d i - predict H w i - a*z i)^2) =
      (∑ i, (2*y i*b i - (b i)^2)) - (∑ i, (y i - predict H w i - a*z i)^2) -
        ∑ i, ((d i)^2 - 2*d i*(b i-res H y z w a i)) := by
    simp only [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro i _
    unfold addNoise res
    ring
  unfold slack dual loss
  linarith only [congrArg (fun v : ℝ => l*v) he]

lemma point_penalty {r d : ℝ} (hd : |d| ≤ r) (v : ℝ) :
    d^2 - 2*d*v ≤ 2*r*|v| + r^2 := by
  have ht := sq_le_sq' (abs_le.mp hd).1 (abs_le.mp hd).2
  have hb := neg_abs_le (d*v)
  rw [abs_mul] at hb
  linarith only [ht,hb,mul_le_mul_of_nonneg_right hd (abs_nonneg v)]

theorem box_lower (hl : 0 < l) (hd : ∀ i, |d i| ≤ r) :
    slack H y z x l w a b - l*debit (res H y z w a) b r ≤
      slack H (addNoise y d) z x l w a b := by
  rw [expansion]
  exact sub_le_sub (le_refl _) (mul_le_mul_of_nonneg_left
    (Finset.sum_le_sum (fun i _ => point_penalty (hd i) _)) hl.le)

lemma adverse_mem (u : Fin N → ℝ) (hr : 0 ≤ r) (i : Fin N) :
    |adverse u b r i| ≤ r := by
  unfold adverse
  split <;> simp [abs_of_nonneg hr]

theorem attained :
    slack H (addNoise y (adverse (res H y z w a) b r)) z x l w a b =
      slack H y z x l w a b - l*debit (res H y z w a) b r := by
  rw [expansion]
  unfold debit
  congr 2
  apply Finset.sum_congr rfl
  intro i _
  unfold adverse
  split
  next h => rw [abs_of_nonneg h]; ring
  next h => rw [abs_of_neg (lt_of_not_ge h)]; ring

/-- Exact worst-case test for the specified witness pair, including a
boundary tie. Failure does not prove that the true winner changes. -/
theorem fixed_iff (hl : 0 < l) (hr : 0 ≤ r) (j i : ℕ) :
    separates j i (slack H y z x l w a b - l*debit (res H y z w a) b r) ↔
      ∀ δ, (∀ k, |δ k| ≤ r) → separates j i (slack H (addNoise y δ) z x l w a b) := by
  constructor
  · intro h δ hδ
    exact monotone h (box_lower H y z x l w a b δ r hl hδ)
  · intro h
    have ha := h _ (adverse_mem b r (res H y z w a) hr)
    rwa [attained] at ha

theorem robust (Z : Fin m → Fin N → ℝ) (j : Fin m) (B : Fin m → Fin N → ℝ)
    (hl : 0 < l) (hr : 0 ≤ r)
    (ok : ∀ i, i ≠ j → separates j.val i.val
       (slack H y (Z j) (Z i) l w a (B i) - l*debit (res H y (Z j) w a) (B i) r)) :
    ∀ δ, (∀ k, |δ k| ≤ r) → winner H (addNoise y δ) Z l j w a := by
  intro δ hδ
  apply certify H _ l w a Z j B hl
  intro i hi
  exact (fixed_iff H y (Z j) (Z i) l w a (B i) r hl hr j.val i.val).mp (ok i hi) δ hδ
end Ridge.Cert
