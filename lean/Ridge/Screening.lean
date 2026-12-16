import Ridge.Model

/-! The explicit-pool rule, Section 11. Both solvers are specified by
global optimality. The two trial vectors may differ. -/
noncomputable section
namespace Ridge.Screen
open Finset
variable {N p : ℕ}

def predict (H : Fin N → Fin p → ℝ) (v : Fin p → ℝ) (i : Fin N) :=
  ∑ j, H i j * v j
def denom (H : Fin N → Fin p → ℝ) (z : Fin N → ℝ) (lam : ℝ)
    (S : Finset (Fin N)) (v : Fin p → ℝ) :=
  lam + lam * (∑ j, (v j)^2) + ∑ i ∈ S, (z i - predict H v i)^2
def optimal (H : Fin N → Fin p → ℝ) (z : Fin N → ℝ) (lam : ℝ)
    (S : Finset (Fin N)) (v : Fin p → ℝ) :=
  ∀ u, denom H z lam S v ≤ denom H z lam S u
def wins (x : ℝ) (i : ℕ) (y : ℝ) (j : ℕ) := y < x ∨ (x = y ∧ i < j)

variable {H : Fin N → Fin p → ℝ} {z : Fin N → ℝ} {lam : ℝ}
  {S : Finset (Fin N)} {v : Fin p → ℝ}

lemma positive (hl : 0 < lam) (S : Finset (Fin N)) (u : Fin p → ℝ) :
    0 < denom H z lam S u := by
  have ha := Finset.sum_nonneg (s := univ) (fun i _ => sq_nonneg (u i))
  have hb := Finset.sum_nonneg (s := S) (fun i _ => sq_nonneg (z i - predict H u i))
  exact add_pos_of_pos_of_nonneg (add_pos_of_pos_of_nonneg hl
    (mul_nonneg hl.le ha)) hb

theorem prefix_bound (hl : 0 < lam) (hs : optimal H z lam S v) (C : ℝ) (u : Fin p → ℝ) :
    C^2 / denom H z lam univ u ≤ C^2 / denom H z lam S v := by
  apply div_le_div_of_nonneg_left (sq_nonneg C) (positive hl S v)
  apply le_trans (hs u)
  unfold denom
  exact add_le_add_right (Finset.sum_le_univ_sum_of_nonneg
    (fun i => sq_nonneg (z i - predict H u i))) _

/-- A strict winner or an earlier equal-scoring candidate cannot be pruned. -/
theorem safe_discard (hl : 0 < lam) (hs : optimal H z lam S v)
    (C L : ℝ) (i j : ℕ) (skip : ¬ wins (C^2 / denom H z lam S v) i L j)
    (u : Fin p → ℝ) : ¬ wins (C^2 / denom H z lam univ u) i L j := by
  intro hw
  have h := prefix_bound hl hs C u
  apply skip
  rcases hw with h1|⟨h1,h2⟩
  · exact Or.inl (h1.trans_le h)
  · rcases h.lt_or_eq with h3|h3
    · exact Or.inl (h1 ▸ h3)
    · exact Or.inr ⟨h3.symm.trans h1,h2⟩

def loss (H : Fin N → Fin p → ℝ) (y z : Fin N → ℝ) (lam : ℝ)
    (v : Fin p → ℝ) (a : ℝ) :=
  (∑ i, (y i - predict H v i - a*z i)^2) + lam*((∑ j, v j^2) + a^2)
def residual (H : Fin N → Fin p → ℝ) (y : Fin N → ℝ) (v : Fin p → ℝ) (i : Fin N) :=
  y i - predict H v i
def normal (H : Fin N → Fin p → ℝ) (y : Fin N → ℝ) (lam : ℝ) (v : Fin p → ℝ) :=
  ∀ u, (∑ i, residual H y v i * predict H u i) = lam * (∑ j, v j*u j)
def shift (v u : Fin p → ℝ) (a : ℝ) (j : Fin p) := v j - a*u j
def cross (H : Fin N → Fin p → ℝ) (y z : Fin N → ℝ) (v : Fin p → ℝ) :=
  ∑ i, residual H y v i * z i

lemma pred_shift (H : Fin N → Fin p → ℝ) (v u : Fin p → ℝ) (a : ℝ) (i : Fin N) :
    predict H (shift v u a) i = predict H v i - a*predict H u i := by
  unfold predict shift
  rw [Finset.mul_sum,← Finset.sum_sub_distrib]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

lemma sum_square {d : ℕ} (f g : Fin d → ℝ) (a : ℝ) :
    (∑ i, (f i - a*g i)^2) = (∑ i, f i^2) - 2*a*(∑ i, f i*g i) +
      a^2*(∑ i, g i^2) := by
  rw [Finset.mul_sum, Finset.mul_sum, ← Finset.sum_sub_distrib, ← Finset.sum_add_distrib]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

variable {y : Fin N → ℝ}

lemma gain_identity (hn : normal H y lam v) (z : Fin N → ℝ) (u : Fin p → ℝ) (a : ℝ) :
    loss H y z lam v 0 - loss H y z lam (shift v u a) a =
    2*a*cross H y z v - a^2*denom H z lam univ u := by
  have h (i : Fin N) : y i - predict H (shift v u a) i - a*z i =
      residual H y v i - a*(z i - predict H u i) := by
    rw [pred_shift]
    unfold residual
    ring
  unfold loss
  simp only [h,zero_mul,sub_zero]
  rw [sum_square (residual H y v) (fun i => z i - predict H u i) a]
  have ht : (∑ i, residual H y v i * (z i - predict H u i)) =
      cross H y z v - lam * (∑ j, v j*u j) := by
    simp only [mul_sub,Finset.sum_sub_distrib,hn u,cross]
  rw [ht]
  unfold shift
  rw [sum_square v u a]
  unfold denom cross residual
  ring

lemma zero_gain (hl : 0 < lam) (hn : normal H y lam v)
    (z : Fin N → ℝ) (w : Fin p → ℝ) :
    loss H y z lam v 0 - loss H y z lam w 0 ≤ 0 := by
  let u := fun j => v j - w j
  have hu : shift v u 1 = w := by funext i; simp [shift,u]
  have h := gain_identity hn (fun _ => 0) u 1
  rw [hu] at h
  have h1 : lam ≤ denom H (fun _ => 0) lam univ u := by
    unfold denom
    exact le_add_of_le_of_nonneg
      (le_add_of_nonneg_right (mul_nonneg hl.le (Finset.sum_nonneg (fun _ _ => sq_nonneg _))))
      (Finset.sum_nonneg (fun _ _ => sq_nonneg _))
  simp only [loss,cross,zero_mul,mul_zero,sub_zero,Finset.sum_const_zero,one_pow,zero_pow
    (by decide : 2 ≠ 0),add_zero] at h ⊢
  linarith only [h,h1]

lemma parabola {D : ℝ} (h : 0 < D) (C a : ℝ) :
    2*a*C - a^2*D ≤ C^2/D := by
  rw [le_div_iff₀ h]
  linarith only [sq_nonneg (C-a*D)]

lemma peak {D : ℝ} (h : 0 < D) (C : ℝ) :
    2*(C/D)*C - (C/D)^2*D = C^2/D := by
  field_simp
  ring

/-- Both inequalities for the ridge gain formula. No rank assumption.
The supplied vectors solve the old normal equations and the auxiliary
least squares problem, respectively. -/
theorem exact_gain (hl : 0 < lam) (hn : normal H y lam v)
    {u : Fin p → ℝ} (hu : optimal H z lam univ u) :
    (∀ w a, loss H y z lam v 0 - loss H y z lam w a ≤
      (cross H y z v)^2 / denom H z lam univ u) ∧
    (∃ w a, loss H y z lam v 0 - loss H y z lam w a =
      (cross H y z v)^2 / denom H z lam univ u) := by
  constructor
  · intro w a
    by_cases ha : a = 0
    · rw [ha]
      exact (zero_gain hl hn z w).trans (div_nonneg (sq_nonneg _) (positive hl _ _).le)
    let d := fun j => (v j - w j)/a
    have hw : shift v d a = w := by
      funext i
      unfold shift d
      rw [mul_div_cancel₀ _ ha,sub_sub_cancel]
    rw [← hw,gain_identity hn]
    exact (parabola (positive hl _ _) _ _).trans
      (div_le_div_of_nonneg_left (sq_nonneg _) (positive hl _ _) (hu d))
  · let a := cross H y z v / denom H z lam univ u
    refine ⟨shift v u a,a,?_⟩
    rw [gain_identity hn]
    exact peak (positive hl _ _) _

theorem no_false_discard (hl : 0 < lam) (hn : normal H y lam v)
    {pfx full : Fin p → ℝ} (hs : optimal H z lam S pfx)
    (hu : optimal H z lam univ full) (L : ℝ) (i j : ℕ)
    (skip : ¬ wins ((cross H y z v)^2 / denom H z lam S pfx) i L j)
    (w : Fin p → ℝ) (a : ℝ) :
    ¬ wins (loss H y z lam v 0 - loss H y z lam w a) i L j := by
  intro hw
  have h := (exact_gain hl hn hu).1 w a
  apply safe_discard hl hs _ L i j skip full
  rcases hw with h1|⟨h1,h2⟩
  · exact Or.inl (h1.trans_le h)
  · rcases h.lt_or_eq with h3|h3
    · exact Or.inl (h1 ▸ h3)
    · exact Or.inr ⟨h3.symm.trans h1,h2⟩
end Ridge.Screen
