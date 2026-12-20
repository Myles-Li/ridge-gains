import Ridge.Screening

/-! Appendix B. A strict cutoff with any downward allowance.
The order within a tie of upper bounds is arbitrary. -/
noncomputable section
namespace Ridge.Screen
open Finset

variable {P K : Finset ℕ} {g u : ℕ → ℝ} {j w : ℕ} {b : ℝ}

/-- A pool winner using the original indices for ties. -/
def firstBest (P : Finset ℕ) (g : ℕ → ℝ) (j : ℕ) :=
  j ∈ P ∧ ∀ i ∈ P, ¬ wins (g i) i (g j) j

lemma firstBest.bound (h : firstBest P g j) (hi : w ∈ P) : g w ≤ g j :=
  le_of_not_gt (fun ht => h.2 w hi (Or.inl ht))

/-- Passing a strict test excludes every omitted contender, including earlier ties. -/
theorem strict_shortlist (sub : K ⊆ P) (localBest : firstBest K g j)
    (upper : ∀ i ∈ P, g i ≤ u i)
    (outside : ∀ i ∈ P, i ∉ K → u i ≤ b) (pass : b < g j) :
    firstBest P g j := by
  refine ⟨sub localBest.1, ?_⟩
  intro i hi
  by_cases hk : i ∈ K
  · exact localBest.2 i hk
  have lt := lt_of_le_of_lt ((upper i hi).trans (outside i hi hk)) pass
  rintro (h | ⟨h, _⟩)
  · exact (lt_asymm lt h)
  · exact (ne_of_lt lt) h

theorem firstBest.unique (hj : firstBest P g j) (hw : firstBest P g w) : j = w := by
  have eq := le_antisymm (hw.bound hj.1) (hj.bound hw.1)
  exact le_antisymm
    (le_of_not_gt (fun h => hj.2 w hw.1 (Or.inr ⟨eq.symm, h⟩)))
    (le_of_not_gt (fun h => hw.2 j hj.1 (Or.inr ⟨eq, h⟩)))

/-- A top-K set passes precisely when it has room for every bound at
or above the adjusted global best score. The maximum outside is attained.
The allowance can depend on the score, with no monotonicity requirement. -/
theorem cutoff_iff {a : ℝ → ℝ} (down : ∀ x, a x ≤ x)
    (sub : K ⊆ P) (localBest : firstBest K g j) (globalBest : firstBest P g w)
    (upper : ∀ i ∈ P, g i ≤ u i) (inside : ∀ i ∈ K, b ≤ u i)
    (outside : ∀ i ∈ P, i ∉ K → u i ≤ b)
    (attain : ∃ i ∈ P, i ∉ K ∧ u i = b) :
    b < a (g j) ↔ (P.filter (fun i => a (g w) ≤ u i)).card ≤ K.card := by
  constructor
  · intro pass
    have best := strict_shortlist sub localBest upper outside
      (lt_of_lt_of_le pass (down _))
    have eq := le_antisymm (best.bound globalBest.1) (globalBest.bound best.1)
    apply card_le_card
    intro i hi
    obtain ⟨hp, hu⟩ := mem_filter.mp hi
    by_contra hk
    rw [eq] at hu
    exact (not_le_of_gt pass) (hu.trans (outside i hp hk))
  · intro size
    have small : b < a (g w) := by
      by_contra! h
      have subset : K ⊆ P.filter (fun i => a (g w) ≤ u i) := by
        intro i hi
        exact mem_filter.mpr ⟨sub hi, h.trans (inside i hi)⟩
      obtain ⟨i, hp, hk, he⟩ := attain
      have mem : i ∈ P.filter (fun i => a (g w) ≤ u i) :=
        mem_filter.mpr ⟨hp, he.symm ▸ h⟩
      exact (not_lt_of_ge size) (card_lt_card ⟨subset, fun back => hk (back mem)⟩)
    have hw : w ∈ K := by
      by_contra hn
      exact (not_le_of_gt small)
        (((down _).trans (upper _ globalBest.1)).trans (outside w globalBest.1 hn))
    rwa [le_antisymm (globalBest.bound (sub localBest.1)) (localBest.bound hw)]

/-- The path may be speculative. Once the check fails, later steps of that
attempt no longer matter for the accept-or-restart decision. -/
def allPass {State : Type} (test : State → Prop) (step : State → State) :
    ℕ → State → Prop
  | 0, _ => True
  | n+1, s => test s ∧ allPass test step n (step s)

theorem path_cutoff_iff {State : Type} {test : State → Prop}
    {next full : State → State} {needed : State → ℕ} {k : ℕ}
    (criterion : ∀ s, test s ↔ needed s ≤ k)
    (agree : ∀ s, test s → next s = full s) (n : ℕ) (s : State) :
    allPass test next n s ↔ allPass (fun x => needed x ≤ k) full n s := by
  induction n generalizing s with
  | zero => exact Iff.rfl
  | succ n ih =>
    simp only [allPass]
    constructor
    · rintro ⟨ok, rest⟩
      rw [agree s ok] at rest
      exact ⟨(criterion s).mp ok, (ih _).mp rest⟩
    · rintro ⟨ok, rest⟩
      have pass := (criterion s).mpr ok
      exact ⟨pass, by rw [agree s pass]; exact (ih _).mpr rest⟩

/-! A one-row prefix and seven identical tail rows. The old feature is a
penalized constant. Both the intercept and the new coefficient are free. -/
def eightLoss (x y w v : ℝ) :=
  (9 - w - x*v)^2 + 7*(9 - w - y*v)^2 + w^2 + v^2

def oneDen (x a : ℝ) := 1 + (x-a)^2 + a^2

/-- The prefix optimum is attained at x/2. With old coefficient 8
the residual equals one on all eight observations. -/
theorem one_row_data (x a w : ℝ) :
    eightLoss 0 0 8 0 = 72 ∧ eightLoss 0 0 8 0 ≤ eightLoss 0 0 w 0 ∧
    oneDen x (x/2) ≤ oneDen x a := by
  unfold eightLoss oneDen
  refine ⟨by norm_num, ?_, ?_⟩
  · linarith only [sq_nonneg (w - 8)]
  · linarith only [sq_nonneg (x - 2*a)]

def oneBound (x y : ℝ) := (x+7*y)^2 / oneDen x (x/2)

/-- Any number of distinct decoys can precede the unique better column
in the ordering by prefix bounds. No optimality oracle is assumed. -/
theorem many_decoys (k : ℕ) :
    ∃ t : Fin k → ℝ, Function.Injective t ∧
      ∀ i, 2 ≤ t i ∧ oneBound 1 (5/4) < oneBound 0 (t i) ∧
        ∀ w v, eightLoss 1 (5/4) 4 4 < eightLoss 0 (t i) w v := by
  refine ⟨fun i => 2 + (i.val : ℝ), ?_, ?_⟩
  · intro i j h
    apply Fin.ext
    have he : (i.val : ℝ) = j.val := add_left_cancel h
    exact_mod_cast he
  · intro i
    have ht : (2:ℝ) ≤ 2 + i.val := le_add_of_nonneg_right (Nat.cast_nonneg _)
    refine ⟨ht, ?_, ?_⟩
    · norm_num [oneBound, oneDen]
      linarith only [ht, sq_nonneg (i.val : ℝ)]
    · intro w v
      unfold eightLoss
      linarith only [sq_nonneg (2*w-9), sq_nonneg v,
        sq_nonneg (9-w-(2+(i.val : ℝ))*v)]

end Ridge.Screen
