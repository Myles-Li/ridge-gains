/-! Appendix C. The state includes the step number, so the same deterministic
update can use a different pool at each step. A path emits the original
candidate index and the entire state after the update. -/
namespace Ridge.Repair

variable {S : Type} (advance : S → Nat → S) (pick full : S → Nat)
    (ok : S → Bool)

def trace : Nat → S → List (Nat × S)
  | 0, _ => []
  | n+1, s =>
    let j := pick s
    let t := advance s j
    (j, t) :: trace n t

def checkpoint : Nat → S → S
  | 0, s => s
  | n+1, s => checkpoint n (advance s (pick s))

/-- Number of consecutive successful tests, truncated at the horizon. -/
def leading : Nat → S → Nat
  | 0, _ => 0
  | n+1, s => if ok s then leading n (advance s (pick s)) + 1 else 0

theorem leading_le (n : Nat) (s : S) : leading advance pick ok n s ≤ n := by
  induction n generalizing s with
  | zero => exact Nat.le_refl 0
  | succ n ih =>
    simp only [leading]
    split
    · exact Nat.succ_le_succ (ih _)
    · exact Nat.zero_le _

variable (sound : ∀ s, ok s = true → pick s = full s)
include sound

/-- The first failure found in the saved attempt has the same position
as the first failure of the test on the reference trajectory. -/
theorem first_failure (n : Nat) (s : S) :
    leading advance pick ok n s = leading advance full ok n s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    by_cases h : ok s = true
    · simp only [leading, h, if_true, sound s h, ih]
    · simp only [leading, if_neg h]

/-- Restore exactly the post-state of the retained prefix. -/
theorem saved_state (n : Nat) (s : S) :
    let k := leading advance pick ok n s
    checkpoint advance pick k s = checkpoint advance full k s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    by_cases h : ok s = true
    · simp only [leading, h, if_true, checkpoint, sound s h]
      exact ih _
    · simp only [leading, if_neg h, checkpoint]

/-- Recompute from the failed step, never reusing its old successor. -/
theorem suffix_replay (n : Nat) (s : S) :
    let k := leading advance pick ok n s
    (trace advance pick n s).take k ++
      trace advance full (n - k) (checkpoint advance pick k s) =
      trace advance full n s := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih =>
    by_cases h : ok s = true
    · simp only [leading, h, if_true, checkpoint, trace, sound s h,
        Nat.succ_sub_succ_eq_sub, List.take_succ_cons, List.cons_append]
      exact congrArg (List.cons (full s, advance s (full s))) (ih _)
    · simp only [leading, if_neg h, List.take_zero, List.nil_append,
        Nat.sub_zero, checkpoint]

/-- Checking a rejected index against dense scoring moves rollback to the
first actual disagreement, even if later speculative states have diverged. -/
theorem rechecked (n : Nat) (s : S) :
    let k := leading advance pick (fun t => ok t || decide (pick t = full t)) n s
    (trace advance pick n s).take k ++
      trace advance full (n - k) (checkpoint advance pick k s) =
      trace advance full n s := by
  apply suffix_replay
  intro t h
  rcases Bool.or_eq_true_iff.mp h with pass | eq
  · exact sound t pass
  · exact of_decide_eq_true eq

end Ridge.Repair
