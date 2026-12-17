import Ridge.Strict

/-! The near-tie example, directly at the level of the penalized two-row
objective. The two competitors are columns (1,0) and (1,2^-55). -/
noncomputable section
namespace Ridge.Close

def step : ℝ := 1/36028797018963968
def radius : ℝ := 1/4 - 1/10000000000000000

def objective (x y t b a : ℝ) := (x-b-a)^2 + (y-b-t*a)^2 + b^2 + a^2
def D (t : ℝ) := 5-2*t+2*t^2
def C (x y t : ℝ) := 2*x-y+t*(2*y-x)
def value (x y t : ℝ) := x^2+y^2-(x+y)^2/3 - (C x y t)^2/(3*D t)
def slope (x y t : ℝ) := C x y t/D t
def base (x y t : ℝ) := (x+y-(1+t)*slope x y t)/3

lemma Dpos (t : ℝ) : 0 < D t := by
  unfold D
  nlinarith [sq_nonneg (t-1/2)]

theorem complete_squares (x y t b a : ℝ) :
    objective x y t b a - value x y t =
      (3*b-x-y+(1+t)*a)^2/3 + (D t*a-C x y t)^2/(3*D t) := by
  have h := Dpos t
  unfold objective value
  field_simp
  unfold C D
  ring

lemma lb (x y t b a : ℝ) : value x y t ≤ objective x y t b a := by
  apply sub_nonneg.mp
  rw [complete_squares]
  have := Dpos t
  positivity

lemma attained (x y t : ℝ) :
    objective x y t (base x y t) (slope x y t) = value x y t := by
  apply sub_eq_zero.mp
  rw [complete_squares]
  have h : D t*slope x y t = C x y t := mul_div_cancel₀ _ (Dpos t).ne'
  rw [h,sub_self]
  have hb : 3*base x y t-y-x+(1+t)*slope x y t = 0 := by unfold base; ring
  rw [show 3*base x y t-x-y+(1+t)*slope x y t = 0 by linarith only [hb]]
  norm_num

lemma compare {x y t : ℝ}
    (h : D t*(C x y 0)^2 < 5*(C x y t)^2) :
    value x y t < value x y 0 := by
  unfold value
  apply sub_lt_sub_left
  rw [div_lt_div_iff₀ (by norm_num [D]) (by have := Dpos t; positivity)]
  rw [show D 0 = 5 by norm_num [D]]
  linarith only [h]

lemma stable {x y : ℝ} (hx : |x-2| ≤ radius) (hy : |y-1| ≤ radius) :
    value x y step < value x y 0 := by
  apply compare
  obtain ⟨hx1,hx2⟩ := abs_le.mp hx
  obtain ⟨hy1,hy2⟩ := abs_le.mp hy
  unfold radius at hx1 hx2 hy1 hy2
  have hs : 0 < step := by norm_num [step]
  have hl : 2 ≤ 2*x-y := by linarith
  have hu : 2*x-y ≤ 4 := by linarith
  have he : 12/10000000000000000 ≤ 2*x-y + 5*(2*y-x) := by linarith
  have hq : (2*x-y)^2 ≤ 16 := by nlinarith
  have hmul := mul_le_mul hl he (by norm_num) (by linarith)
  have hb : 0 < 2*(2*x-y)*(2*x-y+5*(2*y-x)) +
      step*(5*(2*y-x)^2-2*(2*x-y)^2) := by
    have hs' := mul_nonneg hs.le (sq_nonneg (2*y-x))
    have hq' := mul_le_mul_of_nonneg_left hq hs.le
    unfold step at hs' hq' ⊢
    linarith only [hmul,hs',hq']
  unfold C D
  linarith only [mul_pos hs hb]

/-- A single refit of the second column beats every refit of the first,
uniformly in labels within this box. Coefficients may depend on labels. -/
theorem close_strict {x y : ℝ} (hx : |x-2| ≤ radius) (hy : |y-1| ≤ radius) :
    ∃ b a, ∀ v u, objective x y step b a < objective x y 0 v u := by
  refine ⟨base x y step, slope x y step, ?_⟩
  intro v u
  rw [attained]
  exact (stable hx hy).trans_le (lb _ _ _ _ _)

/-- At shift (+1/4,-1/4) the first column strictly wins. -/
theorem close_flip :
    ∃ b a, ∀ v u, objective (9/4) (3/4) 0 b a < objective (9/4) (3/4) step v u := by
  refine ⟨base (9/4) (3/4) 0, slope (9/4) (3/4) 0, ?_⟩
  intro v u
  rw [attained]
  apply lt_of_lt_of_le _ (lb _ _ _ _ _)
  norm_num [value,D,C,step]
end Ridge.Close
