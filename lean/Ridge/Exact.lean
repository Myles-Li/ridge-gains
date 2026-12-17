import Ridge.Check

/-! When exact augmented normal equations are available, the rational
certificate at radius zero can recover every decision, including ties. -/
namespace Ridge.Check
open Finset Ridge.Cert Ridge.Screen
variable {N p m : ℕ}

noncomputable section
lemma tight {H : Fin N → Fin p → ℝ} {y z : Fin N → ℝ} {l : ℝ}
    {w : Fin p → ℝ} {a : ℝ}
    (hn : ∀ k, adj H (res H y z w a) k = l*w k)
    (ha : dot z (res H y z w a) = l*a) :
    dual H y z l (res H y z w a) = l*loss H y z l w a := by
  have ht := gap_identity H y z l w a (res H y z w a)
  simp only [hn,ha,sub_self,zero_pow (by decide : 2 ≠ 0),Finset.sum_const_zero,
    mul_zero,add_zero] at ht
  exact (sub_eq_zero.mp ht).symm

lemma residual_cast (H : Fin N → Fin p → ℚ) (y z : Fin N → ℚ) (w : Fin p → ℚ) (a : ℚ) :
    liftV (residualQ H y z w a) = res (liftM H) (liftV y) (liftV z) (liftV w) a := by
  funext i
  simp only [residualQ,liftV,liftM,res,predict,Rat.cast_sub,Rat.cast_mul,sum_cast]

/-- Only the rivals need exact normal equations. The incumbent can be any
rational fit with a loss good enough to separate it from them. -/
theorem complete_at_zero (H : Fin N → Fin p → ℚ) (y : Fin N → ℚ) (Z : Fin m → Fin N → ℚ)
    (l : ℚ) (j : Fin m) (W : Fin m → Fin p → ℚ) (A : Fin m → ℚ)
    (hl : 0 < l)
    (hw : winner (liftM H) (liftV y) (liftM Z) l j (liftV (W j)) (A j))
    (hn : ∀ i, i ≠ j → ∀ k, adj (liftM H)
      (res (liftM H) (liftV y) (liftV (Z i)) (liftV (W i)) (A i)) k =
      (l:ℝ)*(liftV (W i)) k)
    (ha : ∀ i, i ≠ j → dot (liftV (Z i))
      (res (liftM H) (liftV y) (liftV (Z i)) (liftV (W i)) (A i)) =
      (l:ℝ)*(A i:ℝ)) :
    accept H y Z l j (W j) (A j) (fun i => residualQ H y (Z i) (W i) (A i)) 0 = true := by
  unfold accept
  apply decide_eq_true
  refine ⟨hl,le_refl _,?_⟩
  intro i hi
  let g := margin H y (Z j) (Z i) l (W j) (A j) (residualQ H y (Z i) (W i) (A i)) 0
  have hr : 0 < (l:ℝ) := by exact_mod_cast hl
  have hg : (g:ℝ) =
      (l:ℝ)*loss (liftM H) (liftV y) (liftM Z i) l (liftV (W i)) (A i) -
      (l:ℝ)*loss (liftM H) (liftV y) (liftM Z j) l (liftV (W j)) (A j) := by
    unfold g
    rw [margin_cast,residual_cast,slack,tight (hn i hi) (ha i hi)]
    simp [debit,liftM]
  rcases hw i hi (liftV (W i)) (A i) with h|⟨h,ht⟩
  · have hp : 0 < (g:ℝ) := by rw [hg]; exact sub_pos.mpr (mul_lt_mul_of_pos_left h hr)
    have : 0 < g := by exact_mod_cast hp
    exact Or.inl this
  · have he : 0 = (g:ℝ) := by rw [hg,h,sub_self]
    have : 0 = g := by exact_mod_cast he
    exact Or.inr ⟨this,ht⟩
end
end Ridge.Check
