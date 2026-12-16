import Ridge.Gap

/-! Explicit instances. There are two sign coordinates, one variable
and one switch. Repeating a literal three times makes a unit clause. -/
noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

namespace Family

def u : Fin 2 := 0
def gate : Fin 2 := 1
def atom (b : Bool) : Lit gate := ⟨u,by decide,b⟩
def unitCl (b : Bool) : Clause gate := ⟨atom b, atom b, atom b⟩

def yes (m : ℕ) : Formula gate m := fun _ => unitCl true
def no (m : ℕ) : Formula gate m := fun i => unitCl (decide (i.val = 0))

lemma yesSat (m : ℕ) : Sat (yes m) := by
  exact ⟨fun _ => true, fun _ => Or.inl rfl⟩

lemma noSat (m : ℕ) (hm : 2 ≤ m) : ¬Sat (no m) := by
  rintro ⟨b,h⟩
  have h0 := h ⟨0,by omega⟩
  have h1 := h ⟨1,by omega⟩
  simp [no,Clause.holds,unitCl,Lit.trueAt,atom] at h0 h1
  simp [h0] at h1

def tag : Tag := ⟨1/2,by norm_num,by norm_num⟩
def uniform (k m M : ℕ) : Tags k m M :=
  ⟨fun _ => ⟨tag,tag⟩,fun _ => tag,fun _ => ⟨tag,tag⟩,fun _ => ⟨tag,tag,tag,tag⟩⟩

lemma sizes (d : ℕ) : Size 2 (32+d) (48+d) := by constructor <;> omega

/-- For every size in the family and any choice of row tags the common
estimate exceeds N/60 times each possible low-side gain. There is a
strictly positive low-side gain, so the multiplicative test is nonvacuous. -/
theorem explicit_gap (d : ℕ) (T : Tags 2 (32+d) (48+d)) {r B : ℝ}
    (hr : 0 ≤ r) (hr' : r ≤ eta (48+d)) (hB : Safe (yes (32+d)) T r B) :
    (∃ w, (realize (no (32+d)) T w).agrees r ∧
      0 < (realize (no (32+d)) T w).score) ∧
    (∀ w, (realize (no (32+d)) T w).agrees r →
      n (48+d)/60 * (realize (no (32+d)) T w).score < B) := by
  have S := sizes d
  obtain ⟨w,hw,hp,_⟩ := (linear_gap S (no _) T hr hr').1
  exact ⟨⟨w,hw,hp⟩,indistinguishable S (yes _) (no _) T hr hr'
    (yesSat _) (noSat _ (by omega)) hB⟩

end Family

/-- Approximation in the one-sided direction would decide the sign problem.
This is a pointwise statement, with no computational model in the kernel. -/
theorem approximation_test (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    {r B f : ℝ} (hr : 0 ≤ r) (hr' : r ≤ eta M)
    (safe : Safe F T r B) (small : f < n M/60)
    (factor : ∀ U : ℝ, Safe F T r U → B ≤ f*U) :
    Sat F ↔ 1/12 ≤ B := by
  constructor
  · intro h
    obtain ⟨w,hw,hg⟩ := (threshold S F T hr hr').mp h
    exact hg.trans (safe w hw)
  · intro h
    by_contra hn
    have hb := factor (5/n M) (fun w hw => ((linear_gap S F T hr hr').2.2.2 hn w hw).le)
    have hl : f*(5/n M) < 1/12 := by
      rw [← mul_div_assoc,div_lt_iff₀ S.np]
      linarith only [small]
    exact (not_lt_of_ge (h.trans hb)) hl
end Ridge
