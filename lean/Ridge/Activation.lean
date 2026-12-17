import Ridge.Robust

/-! A box bound for simultaneous label and candidate perturbations.
The old feature matrix and the positive penalty stay fixed. -/
noncomputable section
namespace Ridge.Cert
open Finset Ridge.Screen
variable {N p m : ℕ}

def oneCharge (s t : ℝ) := 2*t*|s| + t^2
def drift (b : Fin N → ℝ) (t : ℝ) := ∑ i, t*|b i|

lemma charge_le {d t : ℝ} (s : ℝ) (hd : |d| ≤ t) :
    (s+d)^2 ≤ s^2 + oneCharge s t := by
  have ha := le_abs_self (d*s)
  rw [abs_mul] at ha
  unfold oneCharge
  linarith only [ha,mul_le_mul_of_nonneg_right hd (abs_nonneg s),
    sq_le_sq' (abs_le.mp hd).1 (abs_le.mp hd).2]

lemma drift_le {d : Fin N → ℝ} {t : ℝ} (b : Fin N → ℝ)
    (hd : ∀ i, |d i| ≤ t) : |dot d b| ≤ drift b t := by
  unfold dot drift
  apply abs_le.mpr
  constructor
  · rw [← Finset.sum_neg_distrib]
    apply Finset.sum_le_sum
    intro i _
    have h := neg_abs_le (d i*b i)
    rw [abs_mul] at h
    linarith only [h,mul_le_mul_of_nonneg_right (hd i) (abs_nonneg (b i))]
  · apply Finset.sum_le_sum
    intro i _
    have h := le_abs_self (d i*b i)
    rw [abs_mul] at h
    exact h.trans (mul_le_mul_of_nonneg_right (hd i) (abs_nonneg _))

lemma relu_transfer {s t e : ℝ} (h : |s-t| ≤ e) : |relu s - relu t| ≤ e := by
  have hn := (abs_nonneg _).trans h
  obtain ⟨hl,hu⟩ := abs_le.mp h
  unfold relu
  apply abs_le.mpr
  constructor <;> rcases le_total 0 s with hs|hs <;> rcases le_total 0 t with ht|ht <;>
    simp only [max_eq_left,max_eq_right,hs,ht] <;> linarith

variable (H : Fin N → Fin p → ℝ) (y z x : Fin N → ℝ) (l : ℝ)
  (w : Fin p → ℝ) (a : ℝ) (b : Fin N → ℝ)

lemma dual_drift {t : ℝ} {d : Fin N → ℝ} (hd : ∀ i, |d i| ≤ t) :
    dual H y x l b - oneCharge (dot x b) (drift b t) ≤ dual H y (addNoise x d) l b := by
  have h : dot (addNoise x d) b = dot x b + dot d b := by
    simp [dot,addNoise,add_mul,Finset.sum_add_distrib]
  unfold dual
  rw [h]
  linarith only [charge_le (dot x b) (drift_le b hd)]

def extra (v : Fin N → ℝ) (r g : ℝ) :=
  ∑ i, (2*g*(|v i|+r)+g^2)

lemma primal_drift {r t : ℝ} {f d : Fin N → ℝ} (hf : ∀ i, |f i| ≤ r)
    (hd : ∀ i, |d i| ≤ t) :
    loss H (addNoise y f) (addNoise z d) l w a ≤
    loss H (addNoise y f) z l w a + extra (res H y z w a) r (|a| * t) := by
  unfold loss
  rw [add_right_comm]
  apply add_le_add_left
  unfold extra
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro i _
  have hh : |-(a*d i)| ≤ |a| * t := by
    rw [abs_neg,abs_mul]
    exact mul_le_mul_of_nonneg_left (hd i) (abs_nonneg _)
  have hs : |res H y z w a i + f i| ≤ |res H y z w a i| + r :=
    (abs_add_le _ _).trans (add_le_add_right (hf i) _)
  have ht := charge_le (res H y z w a i + f i) hh
  have he := mul_le_mul_of_nonneg_left hs ((abs_nonneg _).trans hh)
  unfold oneCharge res at ht
  unfold res at he ⊢
  unfold addNoise
  linarith only [ht,he]

def boxMargin (H : Fin N → Fin p → ℝ) (y z x : Fin N → ℝ) (l : ℝ)
    (w : Fin p → ℝ) (a : ℝ) (b : Fin N → ℝ) (r t s : ℝ) :=
  slack H y z x l w a b - l*debit (res H y z w a) b r -
  l*extra (res H y z w a) r (|a| * t) - oneCharge (dot x b) (drift b s)

theorem joint (Z : Fin m → Fin N → ℝ) (j : Fin m) (B : Fin m → Fin N → ℝ)
    (hl : 0 < l) (r : ℝ) (t : Fin m → ℝ)
    (ok : ∀ i, i ≠ j → separates j.val i.val
       (boxMargin H y (Z j) (Z i) l w a (B i) r (t j) (t i)))
    (f : Fin N → ℝ) (d : Fin m → Fin N → ℝ) (hf : ∀ k, |f k| ≤ r)
    (hd : ∀ i k, |d i k| ≤ t i) :
    winner H (addNoise y f) (fun i => addNoise (Z i) (d i)) l j w a := by
  apply certify H _ l w a _ j B hl
  intro i hi
  apply monotone (ok i hi)
  have hb := box_lower H y (Z j) (Z i) l w a (B i) f r hl hf
  have hp := mul_le_mul_of_nonneg_left (primal_drift H y (Z j) l w a hf (hd j)) hl.le
  have hx := dual_drift H (addNoise y f) (Z i) l (B i) (hd i)
  unfold boxMargin slack
  unfold slack at hb
  linarith only [hb,hp,hx]
end Ridge.Cert
