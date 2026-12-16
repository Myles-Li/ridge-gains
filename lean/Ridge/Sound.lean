import Ridge.Rounding

noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

/-- Four supporting lines to the squared error at the centered low switch. -/
lemma block_loss {x y z w : ℝ} (v : ℝ) (hx : 19/10 ≤ x) (hy : y ≤ 1/10)
    (hz : z ≤ 1/10) (hw : w ≤ 1/10) :
    2 ≤ (x-v)^2 + (y-v)^2 + (z-v)^2 + (w-v)^2 := by
  linarith only [hx,hy,hz,hw,sq_nonneg (x-v-3/2),sq_nonneg (y-v+1/2),
    sq_nonneg (z-v+1/2),sq_nonneg (w-v+1/2)]

lemma sw_loss (S : Size k m M) {u a e : ℝ} (hu : u ≤ -99/100)
    (ha : |a|+|e| ≤ 4*eps M) (B : Four Tag) (v : ℝ) : 2 ≤ (sw u a e B).err v := by
  have hy (b : Tag) : relu ((1+u)/2+a+b.v*e) ≤ 1/10 := by
    apply max_le _ (by norm_num)
    linarith only [hu,ha,S.small,le_abs_self a,(b.bound e).2]
  apply block_loss v _ (hy B.y) (hy B.z) (hy B.w)
  apply le_trans _ (le_relu _)
  linarith only [hu,ha,S.small,neg_abs_le a,(B.x.bound e).1]

lemma low_cost (S : Size k m M) (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (hu : w.u t ≤ -99/100) (ha : |w.a|+|w.e| ≤ 4*eps M) (b h : ℝ) :
    1 + 2*(M:ℝ) ≤ (realize F T w).cost b h := by
  apply le_trans _ (Tail.cost_lb _ b h)
  rw [mul_comm]
  exact add_le_add_right (sum_lower _ 2 (fun i => sw_loss S hu ha (T.sw i) (b+h))) _

lemma small_gain (S : Size k m M) (z : Tail k m M) (b h : ℝ)
    (hi : |z.inner - c M| ≤ eta M) (hc : 1 + 2*(M:ℝ) ≤ z.cost b h) :
    z.gain b h < 5/n M := by
  have he := S.etasmall.trans S.small
  have hx : (1-c M+z.inner)^2 ≤ (11/10:ℝ)^2 :=
    sq_le_sq' (by linarith only [he,(abs_le.mp hi).1]) (by linarith only [he,(abs_le.mp hi).2])
  unfold Tail.gain
  rw [div_lt_div_iff₀ (z.cost_pos b h) S.np]
  have ht := mul_le_mul_of_nonneg_right hx S.np.le
  unfold n at ht ⊢
  linarith only [ht,hc,S.bigM]

theorem sound (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    (hF : ¬ Sat F) (w : Weights k) (feas : (realize F T w).agrees (eta M)) (b h : ℝ) :
    (realize F T w).gain b h < 5/n M := by
  obtain ⟨hu,ha⟩ := force_low S F T w hF feas
  exact small_gain S _ b h feas.1 (low_cost S F T w hu ha b h)

end Ridge
