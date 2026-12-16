import Ridge.Witness
import Ridge.Refit
import Ridge.Sound

/-! Pointwise bounds avoid assuming existence of an extremizing hidden weight. -/
noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

def Pair.nonneg (p : Pair ℝ) := 0 ≤ p.x ∧ 0 ≤ p.y
def Four.nonneg (p : Four ℝ) := 0 ≤ p.x ∧ 0 ≤ p.y ∧ 0 ≤ p.z ∧ 0 ≤ p.w
def Tail.nonneg (z : Tail k m M) :=
  z.aux.nonneg ∧ z.free.nonneg ∧ (∀ i, (z.box i).nonneg) ∧ (∀ i, 0 ≤ z.cl i) ∧
  (∀ i, (z.val i).nonneg) ∧ (∀ i, (z.sw i).nonneg)

lemma ideal_nn (S : Size k m M) (t : Fin k) (b : Fin k → Bool) :
    (ideal t m M b true).nonneg := by
  have h := S.tp
  have hq := S.qp
  have hp (s : Bool) : (bitPair (q k) s).nonneg := by
    cases s <;> simp [Pair.nonneg,bitPair,hq.le]
  refine ⟨?_,?_,?_,?_,fun _ => hp _,?_⟩
  · norm_num [ideal,Four.nonneg]
  · dsimp [ideal,Pair.nonneg]
    constructor <;> positivity
  · simp [ideal,Pair.nonneg]
  · simp [ideal]
  · simp [ideal,Four.nonneg,bitFour]

lemma Tail.mono {z : Tail k m M} {r r' : ℝ} (a : z.agrees r) (h : r ≤ r') :
    z.agrees r' := ⟨a.1.trans h,a.2.trans h⟩

lemma ideal_agrees (S : Size k m M) (t : Fin k) (b : Fin k → Bool) (on : Bool) :
    (ideal t m M b on).agrees 0 := by
  unfold Tail.agrees
  rw [ideal_inner S, ideal_energy S]
  simp

lemma ideal_score (S : Size k m M) (t : Fin k) (b : Fin k → Bool) :
    1/12 ≤ (ideal t m M b true).score :=
  (ideal_gain S t b).trans (Tail.le_score _ _ _)

theorem complete (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    (hs : Sat F) : ∃ w, (realize F T w).agrees 0 ∧ 1/12 ≤ (realize F T w).score := by
  obtain ⟨b,hb⟩ := hs
  refine ⟨weights t M b true, ?_⟩
  rw [realize_ideal S F T b true (fun i => Or.inr (hb i))]
  exact ⟨ideal_agrees S _ _ _, ideal_score S _ _⟩

theorem common_low (S : Size k m M) (F : Formula t m) (T : Tags k m M) :
    ∃ w, (realize F T w).agrees 0 ∧
      0 < (realize F T w).score ∧ (realize F T w).score < 5/n M := by
  let w := weights t M (fun _ => false) false
  let z := realize F T w
  have hw : z = ideal t m M (fun _ => false) false :=
    realize_ideal S F T _ false (fun _ => Or.inl rfl)
  have he : z.agrees 0 := by rw [hw]; exact ideal_agrees S _ _ _
  have hi : z.inner = c M := by rw [hw]; exact ideal_inner S _ _ _
  refine ⟨w,he,?_,?_⟩
  · change 0 < z.score
    unfold Tail.score Tail.gain
    rw [hi, sub_add_cancel]
    exact div_pos (by norm_num) (z.cost_pos _ _)
  · have ht : w.u t ≤ -99/100 := by norm_num [w,weights,assign,sign]
    have ha : |w.a|+|w.e| ≤ 4*eps M := by
      simp only [w,weights,abs_zero,zero_add]
      exact mul_nonneg (by norm_num) S.ep.le
    exact small_gain S z _ _ (Tail.mono he S.etapos.le).1 (low_cost S F T w ht ha _ _)

/-- A safe estimate must dominate every compatible realized score. -/
def Safe (F : Formula t m) (T : Tags k m M) (r B : ℝ) :=
  ∀ w, (realize F T w).agrees r → (realize F T w).score ≤ B

/-- Main gap in Theorem 1, including the stated small absolute tolerances.
The positive witnesses have exact moments. The negative bound is universal. -/
theorem linear_gap (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    {r : ℝ} (hr : 0 ≤ r) (hr' : r ≤ eta M) :
    (∃ w, (realize F T w).agrees r ∧
        0 < (realize F T w).score ∧ (realize F T w).score < 5/n M) ∧
    (∃ z : Tail k m M, z.nonneg ∧ z.agrees r ∧ 1/12 ≤ z.score) ∧
    (Sat F → ∃ w, (realize F T w).agrees r ∧ 1/12 ≤ (realize F T w).score) ∧
    (¬Sat F → ∀ w, (realize F T w).agrees r → (realize F T w).score < 5/n M) := by
  obtain ⟨w,hw,hl⟩ := common_low S F T
  refine ⟨⟨w,Tail.mono hw hr,hl⟩,?_,?_,?_⟩
  · let b : Fin k → Bool := fun _ => false
    exact ⟨ideal t m M b true,ideal_nn S t b,Tail.mono (ideal_agrees S t b true) hr,ideal_score S _ _⟩
  · intro hf
    obtain ⟨v,hv,hs⟩ := complete S F T hf
    exact ⟨v,Tail.mono hv hr,hs⟩
  · intro hn v hv
    exact sound S F T hn v (Tail.mono hv hr') _ _

theorem threshold (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    {r : ℝ} (hr : 0 ≤ r) (hr' : r ≤ eta M) :
    Sat F ↔ ∃ w, (realize F T w).agrees r ∧ 1/12 ≤ (realize F T w).score := by
  have g := linear_gap S F T hr hr'
  refine ⟨g.2.2.1, ?_⟩
  rintro ⟨w,hw,h⟩
  by_contra hn
  have hl : 5/n M < 1/12 := by rw [div_lt_iff₀ S.np]; linarith [S.nbig]
  exact (not_lt_of_ge h) ((g.2.2.2 hn w hw).trans hl)

/-- The same upper estimate on two inputs with identical summaries.
The only changed input rows are the clauses. -/
theorem indistinguishable (S : Size k m M) (F G : Formula t m) (T : Tags k m M)
    {r B : ℝ} (hr : 0 ≤ r) (hr' : r ≤ eta M) (yes : Sat F) (no : ¬ Sat G)
    (safe : Safe F T r B) :
    ∀ w, (realize G T w).agrees r → n M/60 * (realize G T w).score < B := by
  obtain ⟨v,hv,hg⟩ := (threshold S F T hr hr').mp yes
  intro w hw
  have h := (linear_gap S G T hr hr').2.2.2 no w hw
  rw [lt_div_iff₀ S.np] at h
  linarith only [h,hg,safe v hv]
end Ridge
