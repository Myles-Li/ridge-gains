import Ridge.Model

/-! Attainment and exact minimization of the two-variable ridge denominator. -/

noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

lemma pair_shift {d : ℕ} (p : Fin d → Pair ℝ) (x : ℝ) :
    ∑ i, (p i).err x = (∑ i, (p i).err 0) + (d:ℝ)*(2*x^2) -
    (∑ i, (p i).tot)*(2*x) := by
  have h (i : Fin d) :
      (p i).err x = (p i).err 0 + 2*x^2 - (p i).tot*(2*x) := by
    unfold Pair.err Pair.tot
    ring
  calc
    _ = ∑ i, ((p i).err 0 + 2*x^2 - (p i).tot*(2*x)) :=
      Finset.sum_congr rfl (fun i _ => h i)
    _ = _ := by rw [Finset.sum_sub_distrib, Finset.sum_add_distrib, Finset.sum_mul]
                simp [nsmul_eq_mul]

def Four.tot (z : Four ℝ) := z.x+z.y+z.z+z.w

lemma four_shift {d : ℕ} (p : Fin d → Four ℝ) (x : ℝ) :
    ∑ i, (p i).err x = (∑ i, (p i).err 0) + (d:ℝ)*(4*x^2) -
    (∑ i, (p i).tot)*(2*x) := by
  have h (i : Fin d) :
      (p i).err x = (p i).err 0 + 4*x^2 - (p i).tot*(2*x) := by
    unfold Four.err Four.tot
    ring
  calc
    _ = ∑ i, ((p i).err 0 + 4*x^2 - (p i).tot*(2*x)) :=
      Finset.sum_congr rfl (fun i _ => h i)
    _ = _ := by rw [Finset.sum_sub_distrib, Finset.sum_add_distrib, Finset.sum_mul]
                simp [nsmul_eq_mul]

lemma cl_shift {d : ℕ} (p : Fin d → ℝ) (x : ℝ) :
    ∑ i, (p i - x)^2 = (∑ i, (p i - 0)^2) + (d:ℝ)*x^2 -
    (∑ i, p i)*(2*x) := by
  calc
    _ = ∑ i, ((p i - 0)^2 + x^2 - p i*(2*x)) :=
      Finset.sum_congr rfl (fun i _ => by ring)
    _ = _ := by rw [Finset.sum_sub_distrib, Finset.sum_add_distrib, Finset.sum_mul]
                simp [nsmul_eq_mul]

def quad (A B L R x y : ℝ) := A*x^2 + B*y^2 - 2*x*y - 2*L*x - 2*R*y
def optX (A B L R : ℝ) := (B*L + R)/(A*B-1)
def optY (A B L R : ℝ) := (A*R + L)/(A*B-1)

lemma quad_min {A B : ℝ} (L R x y : ℝ) (ha : 2 ≤ A) (hb : 2 ≤ B) :
    quad A B L R (optX A B L R) (optY A B L R) ≤ quad A B L R x y := by
  let u := optX A B L R
  let v := optY A B L R
  have hd : 0 < A*B - 1 := by nlinarith
  have hl : A*u-v = L := by
    dsimp [u,v,optX,optY]
    rw [← mul_div_assoc, ← sub_div, div_eq_iff hd.ne']
    ring
  have hr : B*v-u = R := by
    dsimp [u,v,optX,optY]
    rw [← mul_div_assoc, ← sub_div, div_eq_iff hd.ne']
    ring
  change quad A B L R u v ≤ _
  have he : quad A B L R x y - quad A B L R u v =
      (A-1)*(x-u)^2 + (B-1)*(y-v)^2 + ((x-u)-(y-v))^2 := by
    rw [← hl, ← hr]
    unfold quad
    ring
  apply sub_nonneg.mp
  rw [he]
  have ha' : 0 ≤ A-1 := by linarith
  have hb' : 0 ≤ B-1 := by linarith
  positivity

namespace Tail
variable (z : Tail k m M)
def left := 3 + z.aux.y + z.aux.z + z.aux.w + z.free.tot +
  z.viol + ∑ i, (z.val i).tot
def right := z.aux.x + ∑ i, (z.sw i).tot
def A (k m : ℕ) : ℝ := 9 + 4*(k:ℝ) + m
def B (M : ℕ) : ℝ := 2 + 4*(M:ℝ)

lemma expand (b h : ℝ) :
    z.cost b h = z.cost 0 0 + quad (A k m) (B M) z.left z.right b (b+h) := by
  unfold cost misc
  rw [pair_shift z.box b, pair_shift z.val b, four_shift z.sw (b+h), cl_shift z.cl b]
  unfold quad A B left right viol Pair.tot Pair.err
  simp only [zero_add]
  ring

def bestX := optX (A k m) (B M) z.left z.right
def bestY := optY (A k m) (B M) z.left z.right

theorem minimum (b h : ℝ) : z.cost z.bestX (z.bestY-z.bestX) ≤ z.cost b h := by
  rw [expand,expand z b h, add_sub_cancel]
  apply add_le_add_right
  apply quad_min
  · unfold A
    linarith [Nat.cast_nonneg (α := ℝ) k,Nat.cast_nonneg (α := ℝ) m]
  · unfold B
    linarith [Nat.cast_nonneg (α := ℝ) M]

/-- The actual gain after minimizing the denominator over both coefficients. -/
def score := z.gain z.bestX (z.bestY-z.bestX)

theorem le_score (b h : ℝ) : z.gain b h ≤ z.score :=
  div_le_div_of_nonneg_left (sq_nonneg _) (z.cost_pos _ _) (z.minimum b h)

end Tail
end Ridge
