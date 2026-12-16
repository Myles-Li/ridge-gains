import Ridge.Screening
import Mathlib.Algebra.Order.BigOperators.Ring.Finset

/-! The matching order for exact summaries in Section 3.1, for an
arbitrary design with row squared norms at most two. -/
noncomputable section
namespace Ridge.Screen
open Finset
variable {N p : ℕ} {H : Fin N → Fin p → ℝ}

lemma row_sq {s z a g : ℝ} (hs : 0 < s) (ha : a^2 ≤ 2*g) :
    s*z^2 ≤ (1+2*s)*(s*(z-a)^2 + g) := by
  have h := mul_le_mul_of_nonneg_left ha (by linarith : 0 ≤ 1+2*s)
  linarith only [h,sq_nonneg (2*s*(z-a)-a)]

theorem lower_denominator (hn : 0 < (N:ℝ)) (hH : ∀ i, ∑ j, H i j^2 ≤ 2)
    (z : Fin N → ℝ) (u : Fin p → ℝ) :
    1 + ∑ i, z i^2 ≤ (1+2*(N:ℝ))*denom H z 1 univ u := by
  let P := ∑ j, u j^2
  have hp : 0 ≤ P := Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  have hx (i : Fin N) : (predict H u i)^2 ≤ 2*P :=
    (Finset.sum_mul_sq_le_sq_mul_sq univ (H i) u).trans
      (mul_le_mul_of_nonneg_right (hH i) hp)
  have he : (∑ i, (N:ℝ)*z i^2) ≤
      ∑ i, (1+2*(N:ℝ))*((N:ℝ)*(z i - predict H u i)^2 + P) :=
    Finset.sum_le_sum (fun i _ => row_sq hn (hx i))
  rw [← Finset.mul_sum, ← Finset.mul_sum, Finset.sum_add_distrib, ← Finset.mul_sum,
    Finset.sum_const,card_univ,Fintype.card_fin,nsmul_eq_mul] at he
  apply le_of_mul_le_mul_left _ hn
  unfold denom
  unfold P at he
  linarith only [he,sq_nonneg (N:ℝ)]

lemma trial_zero (H : Fin N → Fin p → ℝ) (z : Fin N → ℝ) :
    denom H z 1 univ (fun _ => 0) = 1 + ∑ i, z i^2 := by
  simp [denom,predict]

/-- Two columns of equal energy and common residual inner product C.
The left-hand column may even ignore ReLU realizability. -/
theorem linear_upper (hn : 0 < (N:ℝ)) (hH : ∀ i, ∑ j, H i j^2 ≤ 2)
    {z y : Fin N → ℝ} (he : ∑ i, z i^2 = ∑ i, y i^2) (C : ℝ)
    {v : Fin p → ℝ} (hv : optimal H y 1 univ v) (u : Fin p → ℝ) :
    C^2 / denom H z 1 univ u ≤
      (1+2*(N:ℝ)) * (C^2 / denom H y 1 univ v) := by
  have hd := hv (fun _ => 0)
  rw [trial_zero,← he] at hd
  have hl := hd.trans (lower_denominator hn hH z u)
  rw [← mul_div_assoc,div_le_div_iff₀ (positive zero_lt_one _ _) (positive zero_lt_one _ _)]
  linarith only [mul_le_mul_of_nonneg_left hl (sq_nonneg C)]
end Ridge.Screen
