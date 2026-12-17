import Ridge.Activation
import Ridge.Check

namespace Ridge.Check
open Finset Ridge.Cert Ridge.Screen
variable {N p m : ℕ}

def boxQ (H : Fin N → Fin p → ℚ) (y z x : Fin N → ℚ) (l : ℚ) (w : Fin p → ℚ)
    (a : ℚ) (b : Fin N → ℚ) (r t s : ℚ) :=
  let g := |a| * t
  let h := ∑ i, s*|b i|
  margin H y z x l w a b r -
    l*(∑ i, (2*g*(|residualQ H y z w a i|+r)+g^2)) -
    (2*|∑ i, x i*b i| * h+h^2)

def acceptBox (H : Fin N → Fin p → ℚ) (y : Fin N → ℚ) (Z : Fin m → Fin N → ℚ)
    (l : ℚ) (j : Fin m) (w : Fin p → ℚ) (a : ℚ) (B : Fin m → Fin N → ℚ)
    (r : ℚ) (t : Fin m → ℚ) : Bool :=
  decide (0 < l ∧ 0 ≤ r ∧ (∀ i, 0 ≤ t i) ∧ ∀ i : Fin m, i ≠ j →
    (0 < boxQ H y (Z j) (Z i) l w a (B i) r (t j) (t i) ∨
      (0 = boxQ H y (Z j) (Z i) l w a (B i) r (t j) (t i) ∧ j.val < i.val)))

theorem box_cast (H : Fin N → Fin p → ℚ) (y z x : Fin N → ℚ) (l : ℚ)
    (w : Fin p → ℚ) (a : ℚ) (b : Fin N → ℚ) (r t s : ℚ) :
    (boxQ H y z x l w a b r t s : ℝ) =
      boxMargin (liftM H) (liftV y) (liftV z) (liftV x) l (liftV w) a (liftV b) r t s := by
  simp only [boxQ,boxMargin,Rat.cast_sub,Rat.cast_add,Rat.cast_mul,Rat.cast_pow,margin_cast,
    sum_cast,abs_cast,extra,oneCharge,drift,dot,res,predict,liftM,liftV,residualQ]
  norm_num
  ring

theorem box_sound (H : Fin N → Fin p → ℚ) (y : Fin N → ℚ) (Z : Fin m → Fin N → ℚ)
    (l : ℚ) (j : Fin m) (w : Fin p → ℚ) (a : ℚ) (B : Fin m → Fin N → ℚ)
    (r : ℚ) (t : Fin m → ℚ) (ok : acceptBox H y Z l j w a B r t = true)
    (f : Fin N → ℝ) (d : Fin m → Fin N → ℝ)
    (hf : ∀ k, |f k| ≤ (r:ℝ)) (hd : ∀ i k, |d i k| ≤ (t i : ℝ)) :
    winner (liftM H) (addNoise (liftV y) f)
      (fun i => addNoise (liftV (Z i)) (d i)) l j (liftV w) a := by
  unfold acceptBox at ok
  obtain ⟨hl,_,_,h⟩ := of_decide_eq_true ok
  refine joint (liftM H) (liftV y) l (liftV w) a (liftM Z) j (liftM B)
    (by exact_mod_cast hl) r (liftV t) ?_ f d hf hd
  intro i hi
  change separates j.val i.val (boxMargin (liftM H) (liftV y) (liftV (Z j))
    (liftV (Z i)) l (liftV w) a (liftV (B i)) r (t j) (t i))
  rw [← box_cast]
  rcases h i hi with h1|⟨h1,h2⟩
  · exact Or.inl (by exact_mod_cast h1)
  · exact Or.inr ⟨by exact_mod_cast h1,h2⟩

end Ridge.Check
