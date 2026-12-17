import Ridge.Robust

/-! A second label test allows complete reoptimization of all coefficients.
A certificate supplies a rational upper bound on an absolute ratio and
a label vector that attains it. No square root enters the comparison. -/
noncomputable section
namespace Ridge.Cert
open Finset Ridge.Screen
variable {N p m : ℕ}

def floorBox (v y : Fin N → ℝ) (r : ℝ) := dot v y - ∑ i, r * |v i|
def pert (v y d : Fin N → ℝ) := dot v (addNoise y d)

lemma floor_spec (v y d : Fin N → ℝ) (r : ℝ) (hd : ∀ i, |d i| ≤ r) :
    floorBox v y r ≤ pert v y d := by
  unfold floorBox pert dot addNoise
  rw [← Finset.sum_sub_distrib]
  apply Finset.sum_le_sum
  intro i _
  have h := neg_abs_le (d i * v i)
  rw [abs_mul] at h
  linarith only [h,mul_le_mul_of_nonneg_right (hd i) (abs_nonneg (v i))]

lemma lin_pert (f g y d : Fin N → ℝ) (t s : ℝ) :
    pert (fun i => t*f i + s*g i) y d = t*pert f y d + s*pert g y d := by
  unfold pert dot
  rw [Finset.mul_sum, Finset.mul_sum, ← Finset.sum_add_distrib]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

def ratioCert (f g y : Fin N → ℝ) (r t : ℝ) :=
  0 < floorBox f y r ∧
  0 ≤ floorBox (fun i => t*f i + 1*g i) y r ∧
  0 ≤ floorBox (fun i => t*f i + (-1)*g i) y r

lemma ratio_upper {f g y : Fin N → ℝ} {r t : ℝ} (ok : ratioCert f g y r t)
    (d : Fin N → ℝ) (hd : ∀ i, |d i| ≤ r) :
    0 < pert f y d ∧ pert g y d ^ 2 ≤ t^2 * pert f y d ^ 2 := by
  have a := ok.2.1.trans (floor_spec _ _ _ _ hd)
  have b := ok.2.2.trans (floor_spec _ _ _ _ hd)
  rw [lin_pert] at a b
  refine ⟨ok.1.trans_le (floor_spec _ _ _ _ hd),?_⟩
  rw [← mul_pow]
  exact sq_le_sq' (by linarith only [a]) (by linarith only [b])

/-- A sufficient test for every perturbation. f and g are the label
response vectors of incumbent and rival. A,B are their denominators. -/
theorem strict_box {f g y : Fin N → ℝ} {r t A B : ℝ} (ok : ratioCert f g y r t)
    (hA : 0 < A) (hB : 0 < B) (ht : A*t^2 < B)
    (d : Fin N → ℝ) (hd : ∀ i, |d i| ≤ r) :
    pert g y d ^ 2 / B < pert f y d ^ 2 / A := by
  obtain ⟨hp,hg⟩ := ratio_upper ok d hd
  rw [div_lt_div_iff₀ hB hA]
  linarith only [mul_le_mul_of_nonneg_right hg hA.le,
    mul_lt_mul_of_pos_right ht (sq_pos_of_pos hp)]

/-- Necessity when the absolute ratio certificate has a matching witness. -/
theorem strict_iff {f g y : Fin N → ℝ} {r t A B : ℝ} (ok : ratioCert f g y r t)
    (hA : 0 < A) (hB : 0 < B) (e : Fin N → ℝ) (he : ∀ i, |e i| ≤ r)
    (hit : pert g y e ^ 2 = t^2 * pert f y e ^ 2) :
    (∀ d : Fin N → ℝ, (∀ i, |d i| ≤ r) →
      pert g y d ^ 2 / B < pert f y d ^ 2 / A) ↔ A*t^2 < B := by
  refine ⟨?_,strict_box ok hA hB⟩
  intro hall
  have h := hall e he
  rw [div_lt_div_iff₀ hB hA,hit] at h
  have hp := (ratio_upper ok e he).1
  apply (mul_lt_mul_iff_left₀ (sq_pos_of_pos hp)).mp
  linarith only [h]

theorem zero_blocks_strict {f g y : Fin N → ℝ} {r A B : ℝ} (hB : 0 < B)
    (e : Fin N → ℝ) (he : ∀ i, |e i| ≤ r) (hit : pert f y e = 0) :
    ¬ (∀ d : Fin N → ℝ, (∀ i, |d i| ≤ r) →
      pert g y d ^ 2 / B < pert f y d ^ 2 / A) := by
  intro hall
  have h := hall e he
  rw [hit,zero_pow (by decide : 2 ≠ 0),zero_div] at h
  exact (not_lt_of_ge (div_nonneg (sq_nonneg _) hB.le)) h

/-- Symmetry links the linear forms to the exact gain in Screening.lean.
The normal equations refer to the old response and the auxiliary fit. -/
theorem response {H : Fin N → Fin p → ℝ} {y z : Fin N → ℝ} {l : ℝ}
    {v u : Fin p → ℝ} (hy : normal H y l v) (hz : normal H z l u) :
    cross H y z v = dot (residual H z u) y := by
  have h1 := hy u
  have h2 := hz v
  have hcomm : ∑ i, u i * v i = ∑ i, v i * u i :=
    Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
  rw [hcomm] at h2
  have he : cross H y z v - dot (residual H z u) y =
      (∑ i, residual H y v i * predict H u i) -
      (∑ i, residual H z u i * predict H v i) := by
    unfold cross dot residual
    rw [← Finset.sum_sub_distrib,← Finset.sum_sub_distrib]
    exact Finset.sum_congr rfl (fun _ _ => by ring)
  rw [h1,h2,sub_self] at he
  exact sub_eq_zero.mp he

theorem strict_refit {H : Fin N → Fin p → ℝ} {y z x : Fin N → ℝ} {l r t : ℝ}
    {u w : Fin p → ℝ} (hl : 0 < l)
    (hz : normal H z l u) (hx : normal H x l w)
    (ok : ratioCert (residual H z u) (residual H x w) y r t)
    (test : denom H z l univ u * t^2 < denom H x l univ w)
    (d : Fin N → ℝ) (hd : ∀ i, |d i| ≤ r)
    {v : Fin p → ℝ} (hv : normal H (addNoise y d) l v) :
    cross H (addNoise y d) x v ^ 2 / denom H x l univ w <
      cross H (addNoise y d) z v ^ 2 / denom H z l univ u := by
  rw [response hv hx,response hv hz]
  exact strict_box ok (positive hl _ _) (positive hl _ _) test d hd

/-- A negative incumbent correlation is handled by negating the entire
incumbent response vector. This leaves its squared gain unchanged. -/
theorem refitted_lead {H : Fin N → Fin p → ℝ} {y z x : Fin N → ℝ} {l r t : ℝ}
    {u w : Fin p → ℝ} (hl : 0 < l)
    (hz : normal H z l u) (hx : normal H x l w)
    (oz : optimal H z l univ u) (ox : optimal H x l univ w)
    (ok : ratioCert (residual H z u) (residual H x w) y r t ∨
      ratioCert (fun i => -residual H z u i) (residual H x w) y r t)
    (test : denom H z l univ u * t^2 < denom H x l univ w)
    (d : Fin N → ℝ) (hd : ∀ i, |d i| ≤ r)
    {v : Fin p → ℝ} (hv : normal H (addNoise y d) l v) :
    ∃ b a, ∀ b' a', loss H (addNoise y d) z l b a < loss H (addNoise y d) x l b' a' := by
  have hlead : cross H (addNoise y d) x v ^ 2 / denom H x l univ w <
      cross H (addNoise y d) z v ^ 2 / denom H z l univ u := by
    rcases ok with h|h
    · exact strict_refit hl hz hx h test d hd hv
    · have h1 := strict_box h (positive hl _ _) (positive hl _ _) test d hd
      rw [response hv hx, response hv hz]
      unfold pert dot at h1
      simp only [neg_mul, Finset.sum_neg_distrib,neg_sq] at h1
      exact h1
  have h0 : loss H (addNoise y d) z l v 0 = loss H (addNoise y d) x l v 0 := by
    simp [loss]
  obtain ⟨b,a,ha⟩ := (exact_gain hl hv oz).2
  refine ⟨b,a,?_⟩
  intro b' a'
  linarith only [ha,h0,hlead,(exact_gain hl hv ox).1 b' a']

end Ridge.Cert
