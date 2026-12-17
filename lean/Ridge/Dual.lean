import Ridge.Screening

/-! Primal and dual witnesses for an augmented ridge fit. The scale factor
λ makes both comparisons polynomial in the input and witness entries. -/
noncomputable section
namespace Ridge.Cert
open Finset Ridge.Screen
variable {N p m : ℕ}

def adj (H : Fin N → Fin p → ℝ) (b : Fin N → ℝ) (j : Fin p) :=
  ∑ i, H i j * b i

def dot (z b : Fin N → ℝ) := ∑ i, z i * b i
def res (H : Fin N → Fin p → ℝ) (y z : Fin N → ℝ) (w : Fin p → ℝ) (a : ℝ) (i : Fin N) :=
  y i - predict H w i - a*z i

def dual (H : Fin N → Fin p → ℝ) (y z : Fin N → ℝ) (l : ℝ) (b : Fin N → ℝ) :=
  l*(∑ i, (2*y i*b i - (b i)^2)) - (∑ j, (adj H b j)^2) - (dot z b)^2

variable (H : Fin N → Fin p → ℝ) (y z : Fin N → ℝ) (l : ℝ)
  (w : Fin p → ℝ) (a : ℝ) (b : Fin N → ℝ)

lemma transpose : (∑ i, predict H w i*b i) = ∑ j, w j * adj H b j := by
  unfold predict adj
  simp only [Finset.sum_mul, Finset.mul_sum]
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro j _
  exact Finset.sum_congr rfl (fun _ _ => by ring)

lemma row_gap :
    (∑ i, (res H y z w a i - b i)^2) =
    (∑ i, (res H y z w a i)^2) - (∑ i, (2*y i*b i - (b i)^2)) +
    2*(∑ j, w j*adj H b j) + 2*a*dot z b := by
  rw [← transpose, dot, Finset.mul_sum, Finset.mul_sum, ← Finset.sum_sub_distrib,
      ← Finset.sum_add_distrib, ← Finset.sum_add_distrib]
  unfold res
  exact Finset.sum_congr rfl (fun _ _ => by ring)

lemma weight_gap :
    (∑ j, (adj H b j - l*w j)^2) = (∑ j, (adj H b j)^2) -
    2*l*(∑ j, w j*adj H b j) + l^2*(∑ j, (w j)^2) := by
  rw [Finset.mul_sum, Finset.mul_sum, ← Finset.sum_sub_distrib,
      ← Finset.sum_add_distrib]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

/-- Exact gap, without normal equations or solver error assumptions. -/
theorem gap_identity :
    l*loss H y z l w a - dual H y z l b =
      l*(∑ i, (res H y z w a i - b i)^2) +
      (∑ j, (adj H b j - l*w j)^2) + (dot z b - l*a)^2 := by
  rw [row_gap,weight_gap]
  unfold loss dual res
  ring

theorem lower (hl : 0 < l) : dual H y z l b ≤ l*loss H y z l w a := by
  apply sub_nonneg.mp
  rw [gap_identity]
  exact add_nonneg (add_nonneg (mul_nonneg hl.le
    (sum_nonneg (fun i _ => sq_nonneg _))) (sum_nonneg (fun j _ => sq_nonneg _)))
    (sq_nonneg _)

/-- A normal-equation residual evaluated *exactly* certifies a loss error.
The right side divided by λ is the usual strong-convexity bound. -/
theorem residual_bound (hl : 0 < l) (v : Fin p → ℝ) (s : ℝ) :
    l*(loss H y z l w a - loss H y z l v s) ≤
    (∑ j, (adj H (res H y z w a) j - l*w j)^2) +
    (dot z (res H y z w a) - l*a)^2 := by
  have h := gap_identity H y z l w a (res H y z w a)
  simp only [sub_self, zero_pow (by decide : 2 ≠ 0), Finset.sum_const_zero,
    mul_zero, zero_add] at h
  linarith only [h,lower H y z l v s (res H y z w a) hl]

/-- A tie is allowed only if the incumbent j is earlier than the rival i. -/
def separates (j i : ℕ) (g : ℝ) := 0 < g ∨ (0 = g ∧ j < i)

lemma monotone {j i : ℕ} {g f : ℝ} (h : separates j i g) (hle : g ≤ f) :
    separates j i f := by
  rcases h with h|⟨h,hj⟩
  · exact Or.inl (h.trans_le hle)
  · rcases hle.lt_or_eq with hlt|he
    · exact Or.inl (by linarith)
    · exact Or.inr ⟨h.trans he,hj⟩

/-- The incumbent exhibits a single fit at least as good as every fit of
each rival, with the correct index on any equal losses. -/
def winner (H : Fin N → Fin p → ℝ) (y : Fin N → ℝ) (Z : Fin m → Fin N → ℝ)
    (l : ℝ) (j : Fin m) (w : Fin p → ℝ) (a : ℝ) :=
  ∀ i, i ≠ j → ∀ v s,
    loss H y (Z j) l w a < loss H y (Z i) l v s ∨
    (loss H y (Z j) l w a = loss H y (Z i) l v s ∧ j.val < i.val)

theorem certify (Z : Fin m → Fin N → ℝ) (j : Fin m) (B : Fin m → Fin N → ℝ)
    (hl : 0 < l) (ok : ∀ i, i ≠ j → separates j.val i.val
      (dual H y (Z i) l (B i) - l*loss H y (Z j) l w a)) :
    winner H y Z l j w a := by
  intro i h v s
  have hs := monotone (ok i h) (sub_le_sub (lower H y (Z i) l v s (B i) hl)
    (le_refl (l*loss H y (Z j) l w a)))
  rcases hs with h1|⟨h1,h2⟩
  · apply Or.inl
    apply (mul_lt_mul_iff_right₀ hl).mp
    linarith only [h1]
  · exact Or.inr ⟨mul_left_cancel₀ hl.ne' (by linarith only [h1]),h2⟩
end Ridge.Cert
