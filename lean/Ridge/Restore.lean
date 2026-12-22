import Ridge.Shortlist
import Ridge.Repair

/-! Connecting the finite selection theorem to the recovery algorithm. -/
namespace Ridge.Repair
open Ridge.Screen

variable {S : Type} (advance : S → Nat → S) (pick full : S → Nat)
    (ok : S → Bool) (pool short : S → Finset Nat) (gain bound : S → Nat → ℝ)
    (outside : S → ℝ)

theorem ridge_recovery
    (localWin : ∀ s, firstBest (short s) (gain s) (pick s))
    (denseWin : ∀ s, firstBest (pool s) (gain s) (full s))
    (subset : ∀ s, short s ⊆ pool s)
    (upper : ∀ s i, i ∈ pool s → gain s i ≤ bound s i)
    (omitted : ∀ s i, i ∈ pool s → i ∉ short s → bound s i ≤ outside s)
    (test : ∀ s, ok s = true → outside s < gain s (pick s))
    (n : Nat) (s : S) :
    let safe := fun u => ok u || decide (pick u = full u)
    ∀ check ∈ [ok, safe],
      let k := leading advance pick check n s
      (trace advance pick n s).take k ++
        trace advance full (n - k) (checkpoint advance pick k s) =
        trace advance full n s := by
  have sound : ∀ u, ok u = true → pick u = full u := by
    intro u h
    exact firstBest.unique (strict_shortlist (subset u) (localWin u)
      (upper u) (omitted u) (test u h)) (denseWin u)
  intro safe check h
  rcases List.mem_cons.mp h with eq | alt
  · subst check
    exact suffix_replay advance pick full ok sound n s
  · have eq := List.mem_singleton.mp alt
    subst check
    exact rechecked advance pick full ok sound n s

end Ridge.Repair
