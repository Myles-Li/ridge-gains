import Ridge.Bounds
noncomputable section
namespace Ridge
open Finset
variable {k m M : ℕ} {t : Fin k}

/-! A direct energy comparison avoids clipping. The unrectified ideal
squares upper-bound the rectified ones, up to a controlled tag error. -/

lemma pair_cap (S : Size k m M) {u e : ℝ} (B : Pair Tag)
    (hu : |u| ≤ 1+12*eps M) (he : |e| ≤ 4*eps M) :
    (vals (q k) u e B).err 0 ≤ 4*(q k)^2 + 132*eps M := by
  have hu2 := sq_one S.ep.le S.small hu
  have h1 := mul_le_mul_of_nonneg_right hu2 (sq_nonneg (q k))
  have hq : (q k)^2 ≤ 1 := by nlinarith [S.qp,S.qh]
  have h2 := mul_le_mul_of_nonneg_left hq S.ep.le
  linarith only [h1,h2,vals_up B S.ep.le S.small S.qp S.qh hu he]

lemma margin (S : Size k m M) {u x : ℝ}
    (h : (4*(q k)^2 + 132*eps M) - x ≤ 100*n M*eps M)
    (hx : x ≤ (2+2*u^2)*(q k)^2 + 60*eps M) : 99/100 ≤ |u| := by
  by_contra! hh
  have hs : u^2 < (99/100:ℝ)^2 := by
    rw [← sq_abs]
    exact (sq_lt_sq₀ (abs_nonneg _) (by norm_num)).mpr hh
  have h1 := mul_lt_mul_of_pos_right hs (sq_pos_of_pos S.qp)
  linarith only [h1,h,hx,S.scale,S.ep,sq_nonneg (q k)]

lemma round_all (S : Size k m M) (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (ha : |w.a|+|w.e| ≤ 4*eps M) (hv : (realize F T w).viol ≤ 8*eps M)
    (hf : (freed w.f).tot ≤ 8*eps M)
    (hr : target k M - eta M ≤ (realize F T w).energy) :
    ∀ i, 99/100 ≤ |w.u i| := by
  let z := realize F T w
  have he : |w.e| ≤ 4*eps M := by linarith [abs_nonneg w.a]
  have hb (i : Fin k) : |w.u i| ≤ 1+12*eps M :=
    box_bound ((box_part F T w i).trans hv) he
  have hcap (i : Fin k) : (z.val i).err 0 ≤ 4*(q k)^2+132*eps M :=
    pair_cap S (T.val i) (hb i) he
  have hg : (∑ j, (z.sw j).err 0) ≤ (M:ℝ)*(4+156*eps M) :=
    sum_upper _ _ (fun j => sw_up (T.sw j) S.ep.le S.small (hb t) ha)
  have h0 : z.misc 0 0 ≤ 20*eps M := misc_bound S F T w ha hv hf
  have hK : (k:ℝ)*(q k)^2 = q k := by
    linarith only [congrArg (fun v : ℝ => v * q k) S.kq]
  have hkn := mul_le_mul_of_nonneg_right S.nk S.ep.le
  have hmn : (M:ℝ)*eps M = n M*eps M/5 := by unfold n; ring
  change target k M - eta M ≤ z.energy at hr
  unfold Tail.energy target at hr
  intro i
  have hd := sum_deficit _ _ hcap i
  apply margin S (x := (z.val i).err 0)
  · linarith only [hr,hd,hK,hkn,hmn,h0,hg,S.neps,S.etasmall,
      sq_nonneg (tau M),mul_nonneg S.np.le S.ep.le]
  · exact vals_up (T.val i) S.ep.le S.small S.qp S.qh (hb i) he

def decode (u : Fin k → ℝ) (i : Fin k) : Bool := decide (0 ≤ u i)

lemma false_lit (l : Lit t) {u : Fin k → ℝ} (hu : ∀ i, 99/100 ≤ |u i|)
    (hf : ¬l.trueAt (decode u)) : l.val u ≤ -99/100 := by
  have h := hu l.idx
  unfold Lit.val
  unfold Lit.trueAt decode at hf
  by_cases h0 : 0 ≤ u l.idx
  · rw [abs_of_nonneg h0] at h
    cases hp : l.pos <;> simp [hp,h0] at hf ⊢
    linarith
  · rw [abs_of_neg (lt_of_not_ge h0)] at h
    cases hp : l.pos <;> simp [hp,h0] at hf ⊢
    linarith

theorem force_low (S : Size k m M) (F : Formula t m) (T : Tags k m M) (w : Weights k)
    (unsat : ¬Sat F) (feas : (realize F T w).agrees (eta M)) :
    w.u t ≤ -99/100 ∧ |w.a|+|w.e| ≤ 4*eps M := by
  obtain ⟨hi,hr⟩ := feas
  obtain ⟨ha,hv,hf⟩ := constraints S F T w
    (by linarith only [(abs_le.mp hi).2])
  have hu := round_all S F T w ha hv hf (by linarith only [(abs_le.mp hr).1])
  refine ⟨?_,ha⟩
  by_contra! hh
  have ht := hu t
  have hp : 99/100 ≤ w.u t := by
    rcases le_total 0 (w.u t) with h|h
    · rwa [abs_of_nonneg h] at ht
    rw [abs_of_nonpos h] at ht
    linarith
  apply unsat
  refine ⟨decode w.u, ?_⟩
  intro i
  by_contra hn
  have hl := false_lit (F i).l hu (fun h => hn (Or.inl h))
  have hm := false_lit (F i).r hu (fun h => hn (Or.inr (Or.inl h)))
  have hr' := false_lit (F i).s hu (fun h => hn (Or.inr (Or.inr h)))
  have hc : (F i).pre w.u + (T.cl i).v*w.e ≤ 8*eps M :=
    (le_relu _).trans ((cl_part F T w i).trans hv)
  unfold Clause.pre at hc
  linarith only [hc,hl,hm,hr',hp,(Tag.bound (T.cl i) w.e).1,
    ha,abs_nonneg w.a,S.small]

end Ridge
