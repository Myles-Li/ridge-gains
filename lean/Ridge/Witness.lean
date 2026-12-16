import Ridge.Scale

noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

def sign (b : Bool) : ℝ := if b then 1 else -1
def assign (t : Fin k) (b : Fin k → Bool) (on : Bool) (i : Fin k) : ℝ :=
  if i = t then sign on else sign (b i)

lemma lit_eval (l : Lit t) (b : Fin k → Bool) (on : Bool) :
    l.val (assign t b on) = if b l.idx = l.pos then (1 : ℝ) else -1 := by
  simp only [Lit.val,assign,l.fresh,if_false,sign]
  cases b l.idx <;> cases l.pos <;> norm_num

lemma lit_lo (l : Lit t) (b : Fin k → Bool) (on : Bool) :
    -1 ≤ l.val (assign t b on) := by
  rw [lit_eval]
  split <;> norm_num

lemma clause_ok (d : Clause t) (b : Fin k → Bool) (on : Bool)
    (h : on = false ∨ d.holds b) : d.pre (assign t b on) ≤ 0 := by
  have h1 := lit_lo d.l b on
  have h2 := lit_lo d.r b on
  have h3 := lit_lo d.s b on
  unfold Clause.pre
  rw [show assign t b on t = sign on by simp [assign]]
  rcases h with h|h|h|h
  · have : sign on = -1 := by simp [h, sign]
    linarith
  · rw [lit_eval d.l,if_pos (show b d.l.idx = d.l.pos from h)]
    have : sign on ≤ 1 := by cases on <;> norm_num [sign]
    linarith
  · rw [lit_eval d.r,if_pos (show b d.r.idx = d.r.pos from h)]
    have : sign on ≤ 1 := by cases on <;> norm_num [sign]
    linarith
  · rw [lit_eval d.s,if_pos (show b d.s.idx = d.s.pos from h)]
    have : sign on ≤ 1 := by cases on <;> norm_num [sign]
    linarith

def weights (t : Fin k) (M : ℕ) (b : Fin k → Bool) (on : Bool) : Weights k :=
  ⟨assign t b on, 0, 0, ⟨3*tau M/5, 4*tau M/5⟩⟩

def bitPair (q : ℝ) (s : Bool) : Pair ℝ :=
  if s then ⟨2*q,0⟩ else ⟨0,2*q⟩
def bitFour (on : Bool) : Four ℝ :=
  if on then ⟨1,1,1,1⟩ else ⟨2,0,0,0⟩

def ideal (t : Fin k) (m M : ℕ) (b : Fin k → Bool) (on : Bool) : Tail k m M :=
  ⟨⟨0,0,0,0⟩, ⟨3*tau M/5,4*tau M/5⟩, fun _ => ⟨0,0⟩, fun _ => 0,
    fun i => bitPair (q k) (if i = t then on else b i), fun _ => bitFour on⟩

lemma assign_eq (t : Fin k) (b : Fin k → Bool) (on : Bool) (i : Fin k) :
    assign t b on i = sign (if i = t then on else b i) := by
  by_cases h : i = t <;> simp [assign,h]

lemma realize_ideal (S : Size k m M) (F : Formula t m) (T : Tags k m M)
    (b : Fin k → Bool) (on : Bool) (h : ∀ i, on = false ∨ (F i).holds b) :
    realize F T (weights t M b on) = ideal t m M b on := by
  have ht := S.tp
  have hq := S.qp
  unfold realize weights ideal
  dsimp only
  congr 1
  · norm_num [aux,relu]
  · simp only [freed,relu_on (by positivity : 0 ≤ 3*tau M/5),
                relu_on (by positivity : 0 ≤ 4*tau M/5)]
  · funext i
    rw [assign_eq]
    cases (if i = t then on else b i) <;> norm_num [box,sign,relu]
  · funext i
    rw [mul_zero,add_zero]
    exact relu_off (clause_ok _ _ _ (h i))
  · funext i
    rw [assign_eq]
    cases (if i = t then on else b i) <;>
      norm_num [vals,bitPair,sign,relu, max_eq_left (by positivity : 0 ≤ 2*q k)]
  · funext i
    cases on <;> norm_num [sw,assign,sign,relu,bitFour]

lemma bit_tot (q : ℝ) (s : Bool) : (bitPair q s).tot = 2*q := by
  cases s <;> simp [bitPair,Pair.tot]
lemma bit_err (q : ℝ) (s : Bool) : (bitPair q s).err 0 = 4*q^2 := by
  cases s <;> simp [bitPair,Pair.err] <;> ring
lemma bit_wt (s : Bool) : (bitFour s).wt = 6 := by
  cases s <;> norm_num [bitFour,Four.wt]
lemma bit_norm (s : Bool) : (bitFour s).err 0 = 4 := by
  cases s <;> norm_num [bitFour,Four.err]

lemma ideal_inner (S : Size k m M) (t : Fin k) (b : Fin k → Bool) (on : Bool) :
    (ideal t m M b on).inner = c M := by
  simp only [Tail.inner, Tail.viol, ideal, bit_tot, bit_wt]
  have e : (k:ℝ)*(2*q k) = 2 := by linarith only [S.kq]
  simp [Pair.tot,nsmul_eq_mul,e,c]
  ring

lemma ideal_energy (S : Size k m M) (t : Fin k) (b : Fin k → Bool) (on : Bool) :
    (ideal t m M b on).energy = target k M := by
  simp only [Tail.energy,ideal,bit_err,bit_norm]
  have e : (k:ℝ)*(4*(q k)^2) = 4*q k := by
    linarith only [congrArg (fun z : ℝ => z * q k) S.kq]
  simp [Tail.misc,Pair.err,nsmul_eq_mul,e,target]
  ring

lemma ideal_cost (S : Size k m M) (t : Fin k) (b : Fin k → Bool) :
    (ideal t m M b true).cost 0 1 = 8 + 4*q k + tau M^2 := by
  simp only [Tail.cost,ideal,bit_err]
  have e : (k:ℝ)*(4*(q k)^2) = 4*q k := by
    linarith only [congrArg (fun z : ℝ => z * q k) S.kq]
  norm_num [Tail.misc,Pair.err,Four.err,bitFour,nsmul_eq_mul,e]
  ring

lemma ideal_gain (S : Size k m M) (t : Fin k) (b : Fin k → Bool) :
    1/12 ≤ (ideal t m M b true).gain 0 1 := by
  unfold Tail.gain
  rw [le_div_iff₀ (Tail.cost_pos _ _ _), ideal_inner S, ideal_cost S]
  have h0 := S.tp
  have h1 := S.te.trans S.small
  nlinarith [S.qh]

end Ridge
