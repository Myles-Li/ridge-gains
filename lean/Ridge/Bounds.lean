import Ridge.Rows
noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

lemma box_part (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (i : Fin k) : ((realize F T w).box i).tot ≤ (realize F T w).viol :=
  le_add_of_le_of_nonneg (sum_one _ _ (fun _ => box_nn _ _ _))
    (Finset.sum_nonneg (fun _ _ => relu_nn _))

lemma cl_part (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (i : Fin m) : (realize F T w).cl i ≤ (realize F T w).viol :=
  le_add_of_nonneg_of_le (Finset.sum_nonneg (fun _ _ => box_nn _ _ _))
    (sum_one _ _ (fun _ => relu_nn _))

lemma box_bound {u e r : ℝ} {B : Pair Tag}
    (hb : (box u e B).tot ≤ 8*r) (he : |e| ≤ 4*r) : |u| ≤ 1 + 12*r := by
  unfold Pair.tot box at hb
  dsimp at hb
  apply abs_le.mpr
  constructor
  · linarith only [hb,he,(B.y.bound e).1,le_relu (-u-1+B.y.v*e),relu_nn (u-1+B.x.v*e)]
  · linarith only [hb,he,(B.x.bound e).1,le_relu (u-1+B.x.v*e),relu_nn (-u-1+B.y.v*e)]

lemma small_square {x : ℝ} (h : x ≤ 1) : (relu x - 0)^2 ≤ relu x := by
  have h1 : relu x ≤ 1 := max_le h zero_le_one
  nlinarith [relu_nn x]

lemma pair_small {x y : ℝ} (h : relu x + relu y ≤ 1) :
    (relu x - 0)^2 + (relu y - 0)^2 ≤ relu x + relu y :=
  add_le_add (small_square (by linarith [relu_nn y,le_relu x]))
    (small_square (by linarith [relu_nn x,le_relu y]))

lemma misc_bound (S : Size k m M) (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (ha : |w.a|+|w.e| ≤ 4*eps M) (hv : (realize F T w).viol ≤ 8*eps M)
    (hf : (freed w.f).tot ≤ 8*eps M) : (realize F T w).misc 0 0 ≤ 20*eps M := by
  let z := realize F T w
  have hs := S.small
  have hb : (∑ i, (z.box i).err 0) ≤ ∑ i, (z.box i).tot := by
    apply Finset.sum_le_sum
    intro i _
    have h : (z.box i).tot ≤ 1 :=
      (box_part F T w i).trans (hv.trans (by linarith only [hs]))
    exact pair_small h
  have hc : (∑ i, (z.cl i - 0)^2) ≤ ∑ i, z.cl i := by
    apply Finset.sum_le_sum
    intro i _
    have h : z.cl i ≤ 1 := (cl_part F T w i).trans (hv.trans (by linarith only [hs]))
    have h0 : 0 ≤ z.cl i := relu_nn _
    nlinarith only [h,h0]
  have ha1 : (z.aux.x-0)^2 + (z.aux.y-0)^2 ≤ z.aux.x + z.aux.y := by
    apply pair_small (x := w.a) (y := -w.a)
    unfold relu
    rw [max_zero_add_max_neg_zero_eq_abs_self]
    linarith [abs_nonneg w.e]
  have ha2 : (z.aux.z-0)^2 + (z.aux.w-0)^2 ≤ z.aux.z + z.aux.w := by
    apply pair_small (x := w.e) (y := -w.e)
    unfold relu
    rw [max_zero_add_max_neg_zero_eq_abs_self]
    linarith [abs_nonneg w.a]
  have ha3 : z.aux.x + z.aux.y + z.aux.z + z.aux.w ≤ 4*eps M :=
    (aux_sum w.a w.e).trans_le ha
  have hf1 : z.free.err 0 ≤ (freed w.f).tot :=
    pair_small (x := w.f.x) (y := w.f.y) (hf.trans (by linarith only [hs]))
  change z.viol ≤ _ at hv
  unfold Tail.viol at hv
  change z.misc 0 0 ≤ _
  unfold Tail.misc
  rw [zero_add]
  linarith only [ha1,ha2,ha3,hb,hc,hv,hf1,hf]

/-- One-sided comparison against the unrectified ideal row. -/
lemma sq_up {x d r : ℝ} (hr : 0 ≤ r) (hs : r ≤ 1/10000) (hx : x ≤ 3) (hd : d ≤ 4*r) :
    (relu (x+d) - 0)^2 ≤ x^2 + 30*r := by
  rw [sub_zero]
  by_cases h : x+4*r ≤ 0
  · rw [relu_off (by linarith : x+d ≤ 0)]
    nlinarith [sq_nonneg x]
  have hh : relu (x+d) ≤ x+4*r := max_le (by linarith) (by linarith)
  have := (sq_le_sq₀ (relu_nn _) (by linarith : 0 ≤ x+4*r)).mpr hh
  nlinarith [mul_le_mul_of_nonneg_right hx hr, mul_le_mul_of_nonneg_right hs hr]

lemma sq_one {u r : ℝ} (hr : 0 ≤ r) (hs : r ≤ 1/10000) (hu : |u| ≤ 1+12*r) :
    u^2 ≤ 1 + 36*r := by
  have := sq_le_sq' (abs_le.mp hu).1 (abs_le.mp hu).2
  nlinarith [mul_le_mul_of_nonneg_right hs hr]

lemma vals_up {u q e r : ℝ} (B : Pair Tag) (hr : 0 ≤ r) (hs : r ≤ 1/10000)
    (hq : 0 < q) (hq1 : q ≤ 1/2) (hu : |u| ≤ 1+12*r) (he : |e| ≤ 4*r) :
    (vals q u e B).err 0 ≤ (2+2*u^2)*q^2 + 60*r := by
  obtain ⟨hl,hh⟩ := abs_le.mp hu
  have hx : (1+u)*q ≤ 3 := by nlinarith [mul_le_mul_of_nonneg_right hh hq.le]
  have hy : (1-u)*q ≤ 3 := by nlinarith [mul_le_mul_of_nonneg_right hl hq.le]
  unfold Pair.err vals
  dsimp
  linarith only [sq_up hr hs hx ((B.x.bound e).2.trans he),
    sq_up hr hs hy ((B.y.bound e).2.trans he)]

lemma sw_up {u a e r : ℝ} (B : Four Tag) (hr : 0 ≤ r) (hs : r ≤ 1/10000)
    (hu : |u| ≤ 1+12*r) (ha : |a|+|e| ≤ 4*r) :
    (sw u a e B).err 0 ≤ 4 + 156*r := by
  obtain ⟨hl,hh⟩ := abs_le.mp hu
  have hx : (3-u)/2 ≤ 3 := by linarith
  have hy : (1+u)/2 ≤ 3 := by linarith
  have h (b : Tag) : a+b.v*e ≤ 4*r := by linarith [(b.bound e).2,le_abs_self a]
  unfold Four.err sw
  dsimp
  simp only [add_assoc]
  linarith only [sq_up hr hs hx (h B.x),sq_up hr hs hy (h B.y),
    sq_up hr hs hy (h B.z),sq_up hr hs hy (h B.w),sq_one hr hs hu]
end Ridge
