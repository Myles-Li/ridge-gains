import Ridge.Scale

/-! Numerical side conditions for the positive-residual construction.
The five possible residual values and the two possible old feature
values suffice for pointwise label bounds. -/
noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

def delta (M : ℕ) := 1/(8*n M)

def residualMass (k m M : ℕ) : ℝ :=
  (1/4 - c M) + 3/8 + 4*(1/2) + 2*(1/8) +
    (4*(k:ℝ) + (m:ℝ) + 6*(M:ℝ))/(8*n M)

def featureMass (M : ℕ) : ℝ := 1/2 + (6*(M:ℝ))/(8*n M)

def rowResidual (M : ℕ) (r : ℝ) :=
  r = 1/4 - c M ∨ r = 3/8 ∨ r = 1/2 ∨ r = 1/8 ∨ r = delta M ∨ r = 3*delta M

def label (k m M : ℕ) (r h : ℝ) := r + residualMass k m M + h*featureMass M

lemma mass_eq (S : Size k m M) : (6*(M:ℝ))/(8*n M) = 3/20 := by
  rw [div_eq_iff (by have := S.np; positivity : 0 < 8*n M).ne']
  unfold n
  ring

lemma summary_interior (S : Size k m M) : 15/100 < c M ∧ c M < 16/100 := by
  have hp : 0 < 8*n M := by have := S.np; positivity
  have h1 : 0 < 2/(8*n M) := by positivity
  have h2 : 2/(8*n M) ≤ 1/500 := by
    rw [div_le_iff₀ hp]
    linarith only [S.nbig]
  unfold c
  rw [add_div,mass_eq S]
  constructor <;> linarith only [h1,h2,S.tp,S.te,S.small]

theorem positive_labels (S : Size k m M) {r h : ℝ}
    (hr : rowResidual M r) (hh : h = 0 ∨ h = 1) :
    0 < delta M ∧ delta M ≤ r ∧ r ≤ 1/2 ∧ 0 < label k m M r h ∧ label k m M r h < 5 := by
  obtain ⟨hc0,hc1⟩ := summary_interior S
  have hp : 0 < 8*n M := by have := S.np; positivity
  have hd : 0 < delta M := one_div_pos.mpr hp
  have hd1 : delta M ≤ 1/100 := by
    unfold delta
    rw [div_le_iff₀ hp]
    linarith only [S.nbig]
  have rr : delta M ≤ r ∧ r ≤ 1/2 := by
    rcases hr with h|h|h|h|h|h <;> constructor <;> linarith
  have ht : (M:ℝ) = 8+4*(k:ℝ)+(m:ℝ) := by exact_mod_cast S.rows
  have hl : 0 ≤ (4*(k:ℝ) + m + 6*(M:ℝ))/(8*n M) := by positivity
  have hu : (4*(k:ℝ) + m + 6*(M:ℝ))/(8*n M) ≤ 7/40 := by
    rw [div_le_iff₀ hp]
    unfold n
    linarith only [ht]
  refine ⟨hd,rr.1,rr.2,?_⟩
  unfold label residualMass featureMass
  rw [mass_eq S]
  rcases hh with rfl|rfl <;> constructor <;>
    linarith only [hd,rr.1,rr.2,hu,hl,hc0,hc1]

/-- Table 3's tag assignment on the N = 5 M global row indices. -/
def rowTag (i : Fin (5*M)) : Tag where
  v := ((i.val : ℝ)+1)/((5*M : ℕ)+1 : ℝ)
  lo := by positivity
  hi := by
    rw [div_le_iff₀ (by positivity)]
    have h : (i.val : ℝ) < ((5*M : ℕ) : ℝ) := by exact_mod_cast i.isLt
    linarith

lemma rowTag_strict (i : Fin (5*M)) : 0 < (rowTag i).v ∧ (rowTag i).v < 1 := by
  unfold rowTag
  dsimp
  constructor
  · positivity
  · rw [div_lt_iff₀ (by positivity)]
    have h : (i.val : ℝ) < ((5*M : ℕ) : ℝ) := by exact_mod_cast i.isLt
    linarith

lemma rowTag_inj : Function.Injective (fun i : Fin (5*M) => (rowTag i).v) := by
  intro i j hij
  have he : (i.val:ℝ)+1 = (j.val:ℝ)+1 :=
    (div_left_inj' (by positivity : (0:ℝ) < ((5*M : ℕ):ℝ)+1).ne').mp hij
  apply Fin.ext
  exact_mod_cast (add_right_cancel he)
end Ridge
