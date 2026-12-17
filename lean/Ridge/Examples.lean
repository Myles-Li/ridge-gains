import Ridge.Exact

/-! A two-row example where a binary64 score comparison loses the sign.
The coefficients are rational witnesses, not solutions assumed optimal. -/
namespace Ridge.Check.Examples
open Ridge.Check
def H : Fin 2 → Fin 1 → ℚ := fun _ _ => 1
def y : Fin 2 → ℚ := fun i => if i.val = 0 then 2 else 1
def Z (t : ℚ) : Fin 2 → Fin 2 → ℚ :=
  fun j i => if i.val = 0 then 1 else if j.val = 0 then 0 else t
def w : Fin 1 → ℚ := fun _ => 4/5
def B : Fin 2 → Fin 2 → ℚ := fun _ i => if i.val = 0 then 3/5 else 1/5

set_option maxHeartbeats 1000000 in
theorem close_pass : accept H y (Z (1/36028797018963968)) 1 1 w (3/5) B
    (1/4294967296) = true := by decide +kernel

theorem close_wins :
    ∀ d : Fin 2 → ℝ, (∀ i, |d i| ≤ ((1/4294967296:ℚ):ℝ)) →
      Ridge.Cert.winner (liftM H) (Ridge.Cert.addNoise (liftV y) d)
        (liftM (Z (1/36028797018963968))) (1:ℚ) 1 (liftV w) (↑(3/5:ℚ)) :=
  sound _ _ _ _ _ _ _ _ _ close_pass

theorem first_tie : accept H y (Z 0) 1 0 w (3/5) B 0 = true := by decide +kernel

theorem later_tie_rejected : accept H y (Z 0) 1 1 w (3/5) B 0 = false := by decide +kernel

theorem excessive_rejected : accept H y (Z (1/36028797018963968)) 1 1 w (3/5) B
    (1/16777216) = false := by decide +kernel
end Ridge.Check.Examples
