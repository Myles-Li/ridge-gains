import Ridge.Model

noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

lemma sum_upper {d : ℕ} (f : Fin d → ℝ) (b : ℝ) (h : ∀ i, f i ≤ b) :
    ∑ i, f i ≤ (d : ℝ) * b := by
  simpa [nsmul_eq_mul] using (Finset.sum_le_sum (s := Finset.univ) (fun i _ => h i))

lemma sum_lower {d : ℕ} (f : Fin d → ℝ) (b : ℝ) (h : ∀ i, b ≤ f i) :
    (d : ℝ) * b ≤ ∑ i, f i := by
  simpa [nsmul_eq_mul] using (Finset.sum_le_sum (s := Finset.univ) (fun i _ => h i))

lemma sum_one {d : ℕ} (f : Fin d → ℝ) (i : Fin d) (h : ∀ j, 0 ≤ f j) :
    f i ≤ ∑ j, f j :=
  Finset.single_le_sum (f := f) (fun j _ => h j) (Finset.mem_univ i)

lemma sum_deficit {d : ℕ} (f : Fin d → ℝ) (b : ℝ) (h : ∀ i, f i ≤ b) (j : Fin d) :
    b - f j ≤ (d : ℝ)*b - ∑ i, f i := by
  simpa [Finset.sum_sub_distrib, nsmul_eq_mul] using
    sum_one (fun i => b - f i) j (fun i => sub_nonneg.mpr (h i))

namespace Size
variable (S : Size k m M)
include S
lemma bigM : 48 ≤ (M : ℝ) := by exact_mod_cast S.big
lemma nk : (k : ℝ) ≤ (M : ℝ) := by
  have h := S.rows
  exact_mod_cast (show k ≤ M by omega)
lemma nbig : 240 ≤ n M := by unfold n; linarith [S.bigM]
lemma np : 0 < n M := by linarith [S.nbig]
lemma kp : 0 < (k : ℝ) := by
  have h : 2 ≤ (k : ℝ) := by exact_mod_cast S.hk
  linarith
lemma qp : 0 < q k := by unfold q; exact one_div_pos.mpr S.kp
lemma qh : q k ≤ 1/2 := by
  have h : 2 ≤ (k : ℝ) := by exact_mod_cast S.hk
  unfold q
  exact div_le_div_of_nonneg_left (by norm_num) (by norm_num) h
lemma kq : (k : ℝ) * q k = 1 := by
  unfold q
  rw [mul_comm, one_div_mul_cancel S.kp.ne']
lemma tp : 0 < tau M := by
  have h := S.np
  unfold tau
  positivity
lemma ep : 0 < eps M := mul_pos S.np S.tp
lemma te : tau M ≤ eps M := by
  unfold eps
  exact le_mul_of_one_le_left S.tp.le (by linarith [S.nbig])
lemma scale : n M * eps M ≤ (q k)^2 / 10000 := by
  have hn := S.np
  have hk := S.kp
  have hkn : (k : ℝ) ≤ n M := by unfold n; linarith [S.nk,S.bigM]
  have hs := (sq_le_sq₀ hk.le hn.le).mpr hkn
  unfold eps tau q
  field_simp
  nlinarith
lemma neps : eps M ≤ n M * eps M :=
  le_mul_of_one_le_left S.ep.le (by linarith [S.nbig])
lemma small : eps M ≤ 1/10000 := by
  have h : q k ^ 2 ≤ 1 := by nlinarith [S.qh, S.qp]
  linarith [S.scale, S.neps]
lemma etapos : 0 < eta M := by unfold eta; have := S.tp; positivity
lemma etasmall : eta M ≤ eps M := by
  unfold eta
  linarith [S.te,S.tp]
end Size
end Ridge
