import Ridge.Scale

noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

lemma box_nn (u e : ℝ) (b : Pair Tag) : 0 ≤ (box u e b).tot :=
  add_nonneg (relu_nn _) (relu_nn _)

lemma vals_lb (q u e : ℝ) (b : Pair Tag) :
    2*q - 2*|e| ≤ (vals q u e b).tot := by
  unfold vals Pair.tot
  dsimp
  linarith only [(b.x.bound e).1,(b.y.bound e).1,
    le_relu ((1+u)*q+b.x.v*e),le_relu ((1-u)*q+b.y.v*e)]

lemma sw_lb (u a e : ℝ) (b : Four Tag) :
    6 - 6*(|a|+|e|) ≤ (sw u a e b).wt := by
  unfold sw Four.wt
  dsimp
  linarith only [(b.x.bound e).1,(b.y.bound e).1,(b.z.bound e).1,(b.w.bound e).1,
    neg_abs_le a,le_relu ((3-u)/2+a+b.x.v*e),le_relu ((1+u)/2+a+b.y.v*e),
    le_relu ((1+u)/2+a+b.z.v*e),le_relu ((1+u)/2+a+b.w.v*e)]

lemma aux_sum (a e : ℝ) :
    (aux a e).x + (aux a e).y + (aux a e).z + (aux a e).w = |a|+|e| := by
  change (max a 0 + max (-a) 0) + max e 0 + max (-e) 0 = _
  rw [add_assoc, max_zero_add_max_neg_zero_eq_abs_self,
    max_zero_add_max_neg_zero_eq_abs_self]

lemma freed_nn (p : Pair ℝ) : 0 ≤ (freed p).tot :=
  add_nonneg (relu_nn _) (relu_nn _)

lemma viol_nn (F : Formula t m) (T : Tags k m M) (w : Weights k) :
    0 ≤ (realize F T w).viol :=
  add_nonneg (Finset.sum_nonneg (fun _ _ => box_nn _ _ _))
    (Finset.sum_nonneg (fun _ _ => relu_nn _))

lemma constraints (S : Size k m M) (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (h : (realize F T w).inner ≤ c M + eta M) :
    |w.a| + |w.e| ≤ 4*eps M ∧ (realize F T w).viol ≤ 8*eps M ∧
    (freed w.f).tot ≤ 8*eps M := by
  let z := realize F T w
  let A := |w.a|+|w.e|
  have ha : 0 ≤ A := add_nonneg (abs_nonneg _) (abs_nonneg _)
  have hf := freed_nn w.f
  have hv : 0 ≤ z.viol := viol_nn F T w
  have hp : (k:ℝ)*(2*q k-2*|w.e|) ≤ ∑ i, (z.val i).tot :=
    sum_lower _ _ (fun i => vals_lb _ _ _ _)
  have hg : (M:ℝ)*(6-6*A) ≤ ∑ i, (z.sw i).wt :=
    sum_lower _ _ (fun i => sw_lb _ _ _ _)
  have hA : 2*(k:ℝ)*|w.e| + 6*(M:ℝ)*A ≤ 2*n M*A := by
    have h1 := mul_le_mul_of_nonneg_right S.nk (abs_nonneg w.e)
    have h2 := mul_le_mul_of_nonneg_left (show |w.e| ≤ A from
      le_add_of_nonneg_left (abs_nonneg w.a)) (Nat.cast_nonneg M : 0 ≤ (M:ℝ))
    unfold n
    linarith only [h1,h2,mul_nonneg (Nat.cast_nonneg M) ha]
  have h0 : A/2 + (freed w.f).tot/8 +
      (z.viol + (∑ i, (z.val i).tot) + ∑ i, (z.sw i).wt) / (8*n M) ≤
      (2+6*(M:ℝ))/(8*n M) + 7*tau M/40 + eta M := by
    unfold Tail.inner at h
    rw [show z.aux.x + z.aux.y + z.aux.z + z.aux.w = A from aux_sum w.a w.e] at h
    exact h
  have h1 : (z.viol + (∑ i, (z.val i).tot) + ∑ i, (z.sw i).wt - (2+6*(M:ℝ))) /
      (8*n M) ≤ tau M - A/2 - (freed w.f).tot/8 := by
    rw [sub_div]
    unfold eta at h0
    linarith only [h0,S.tp]
  rw [div_le_iff₀ (by have := S.np; positivity)] at h1
  have key : 2*n M*A + z.viol + n M*(freed w.f).tot ≤ 8*eps M := by
    unfold eps
    linarith only [h1,hp,hg,hA,S.kq]
  have h2 : A ≤ n M*A := le_mul_of_one_le_left ha (by linarith [S.nbig])
  have h3 : (freed w.f).tot ≤ n M*(freed w.f).tot :=
    le_mul_of_one_le_left hf (by linarith [S.nbig])
  change A ≤ _ ∧ z.viol ≤ _ ∧ _
  constructor
  · linarith only [key,h2,h3,hf,hv]
  constructor <;> linarith only [key,h2,h3,hf,hv,ha]

end Ridge
