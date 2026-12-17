import Ridge.Robust

/-! An executable rational accept/reject test with a real-valued soundness theorem.
The generator of the primal and dual vectors is not part of the trust boundary. -/

namespace Ridge.Check
open Finset Ridge.Cert Ridge.Screen
variable {N p m : ℕ}

def residualQ (H : Fin N → Fin p → ℚ) (y z : Fin N → ℚ) (w : Fin p → ℚ)
    (a : ℚ) (i : Fin N) := y i - (∑ j, H i j*w j) - a*z i

def margin (H : Fin N → Fin p → ℚ) (y z x : Fin N → ℚ)
    (l : ℚ) (w : Fin p → ℚ) (a : ℚ) (b : Fin N → ℚ) (r : ℚ) :=
  let u := residualQ H y z w a
  let primal := (∑ i, (u i)^2) + l*((∑ j, w j^2)+a^2)
  let bound := l*(∑ i, (2*y i*b i - (b i)^2)) -
    (∑ j, (∑ i, H i j*b i)^2) - (∑ i, x i*b i)^2
  bound - l*primal - l*(∑ i, (2*r*|b i-u i| + r^2))

def accept (H : Fin N → Fin p → ℚ) (y : Fin N → ℚ) (Z : Fin m → Fin N → ℚ)
    (l : ℚ) (j : Fin m) (w : Fin p → ℚ) (a : ℚ) (B : Fin m → Fin N → ℚ) (r : ℚ) : Bool :=
  decide (0 < l ∧ 0 ≤ r ∧ ∀ i : Fin m, i ≠ j →
    (0 < margin H y (Z j) (Z i) l w a (B i) r ∨
      (0 = margin H y (Z j) (Z i) l w a (B i) r ∧ j.val < i.val)))

noncomputable section

def liftV (u : Fin N → ℚ) (i : Fin N) : ℝ := u i
def liftM (H : Fin N → Fin p → ℚ) (i : Fin N) := liftV (H i)

lemma sum_cast (s : Finset (Fin N)) (f : Fin N → ℚ) :
    ((∑ i ∈ s, f i : ℚ) : ℝ) = ∑ i ∈ s, (f i : ℝ) := by
  induction s using Finset.induction_on with
  | empty => simp
  | @insert i s hi ih => rw [sum_insert hi, sum_insert hi,Rat.cast_add,ih]

lemma abs_cast (x : ℚ) : (↑|x| : ℝ) = |(x:ℝ)| := by
  rcases le_total 0 x with h|h
  · rw [abs_of_nonneg h,abs_of_nonneg (Rat.cast_nonneg.mpr h)]
  · have h' : (x:ℝ) ≤ 0 := by exact_mod_cast h
    rw [abs_of_nonpos h,abs_of_nonpos h',Rat.cast_neg]

theorem margin_cast (H : Fin N → Fin p → ℚ) (y z x : Fin N → ℚ) (l : ℚ)
    (w : Fin p → ℚ) (a : ℚ) (b : Fin N → ℚ) (r : ℚ) :
    (margin H y z x l w a b r : ℝ) =
      slack (liftM H) (liftV y) (liftV z) (liftV x) l (liftV w) a (liftV b) -
      (l:ℝ)*debit (res (liftM H) (liftV y) (liftV z) (liftV w) a) (liftV b) r := by
  simp only [margin,residualQ,slack,dual,adj,dot,loss,predict,debit,res,liftM,liftV,
    Rat.cast_sub,Rat.cast_add,Rat.cast_mul,Rat.cast_pow,sum_cast,abs_cast]
  norm_num

/-- If the executable test returns true, this very fit of candidate j beats
every real refit of every other candidate, with ties resolved by index.
Each label can vary independently by up to r, including the endpoints. -/
theorem sound (H : Fin N → Fin p → ℚ) (y : Fin N → ℚ) (Z : Fin m → Fin N → ℚ)
    (l : ℚ) (j : Fin m) (w : Fin p → ℚ) (a : ℚ) (B : Fin m → Fin N → ℚ) (r : ℚ)
    (ok : accept H y Z l j w a B r = true) :
    ∀ d : Fin N → ℝ, (∀ i, |d i| ≤ (r:ℝ)) →
      winner (liftM H) (addNoise (liftV y) d) (liftM Z) l j (liftV w) a := by
  unfold accept at ok
  obtain ⟨hl,hr,h⟩ := of_decide_eq_true ok
  apply robust (liftM H) (liftV y) l (liftV w) a r (liftM Z) j (liftM B)
    (by exact_mod_cast hl) (by exact_mod_cast hr)
  intro i hi
  change separates j.val i.val (slack (liftM H) (liftV y) (liftV (Z j))
    (liftV (Z i)) l (liftV w) a (liftV (B i)) -
    (l:ℝ)*debit (res (liftM H) (liftV y) (liftV (Z j)) (liftV w) a) (liftV (B i)) r)
  rw [← margin_cast]
  rcases h i hi with h1|⟨h1,h2⟩
  · exact Or.inl (by exact_mod_cast h1)
  · exact Or.inr ⟨by exact_mod_cast h1,h2⟩
end
end Ridge.Check
