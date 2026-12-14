import Disola.Source
import Disola.US.RegE

/-!
# A model of `contracts/MandateVault.sol`, and what it does and does not guarantee

Hand-translated from the Solidity source; nothing extracts or checks the
correspondence mechanically. Values are `Nat`: Solidity 0.8 reverts on
overflow, so an overflowing call is a revert in both. The `uint64` cast of
`block.timestamp` is ignored. Reentrancy is not modelled (state is written
before the external call, which helps, but this file does not prove anything
about it). A transfer the recipient refuses (`TransferFailed`) is modelled
only as "amount exceeds the balance". The contract's `queuedSum` cache is
modelled as `sumAmt queue`; that they agree is tested in Hardhat (the
sliding-window oracle test), not proved here.

History: the first version of the contract (before 2026-12-14) had a
tumbling period window and no withdraw. This file proved that it allowed
twice the period limit inside two seconds and locked the balance forever
after `revoke()`. The contract now has a sliding window and a principal
`withdraw`; the theorems below are about the fixed contract.
-/

namespace Disola.Contract

/-- `MAX_PAYMENTS_IN_WINDOW`. -/
def maxInWindow : Nat := 128

structure Vault where
  agent : Nat
  perTxLimit : Nat
  periodLimit : Nat
  periodSeconds : Nat
  revoked : Bool
  /-- payee ↦ LEI, 0 = not approved. -/
  payeeLei : Nat → Nat
  /-- The on-chain queue `spends[spendHead .. spendTail)`: (time, amount),
  oldest first. -/
  queue : List (Nat × Nat)
  balance : Nat

inductive Err where
  | notAgent | revoked | payeeNotApproved | zeroAmount | overPerTx | overPeriod
  | tooManyPayments | transferFailed | notPrincipal
  deriving DecidableEq, Repr

def sumAmt : List (Nat × Nat) → Nat
  | [] => 0
  | q :: qs => q.2 + sumAmt qs

/-- The pruning loop at the top of `pay`: pop from the head while the head
has left the window (`at + periodSeconds <= block.timestamp`). -/
def prune (period now : Nat) : List (Nat × Nat) → List (Nat × Nat)
  | [] => []
  | q :: qs => if q.1 + period ≤ now then prune period now qs else q :: qs

/-- `pay(payee, amount, _)` called by `sender` at time `now`. Mirrors the
order of checks in the Solidity source. -/
def pay (v : Vault) (sender payee amount now : Nat) : Except Err Vault :=
  if sender ≠ v.agent then .error .notAgent
  else if v.revoked then .error .revoked
  else if v.payeeLei payee = 0 then .error .payeeNotApproved
  else if amount = 0 then .error .zeroAmount
  else if amount > v.perTxLimit then .error .overPerTx
  else if sumAmt (prune v.periodSeconds now v.queue) + amount > v.periodLimit then .error .overPeriod
  else if (prune v.periodSeconds now v.queue).length ≥ maxInWindow then .error .tooManyPayments
  else if amount > v.balance then .error .transferFailed
  else .ok { v with queue := prune v.periodSeconds now v.queue ++ [(now, amount)],
                    balance := v.balance - amount }

def revoke (v : Vault) : Vault := { v with revoked := true }

/-- `withdraw(to, amount)` called by `sender`; `principal` is immutable. -/
def withdraw (principal : Nat) (v : Vault) (sender amount : Nat) : Except Err Vault :=
  if sender ≠ principal then .error .notPrincipal
  else if amount > v.balance then .error .transferFailed
  else .ok { v with balance := v.balance - amount }

/-- Every successful payment came from the agent, to an approved payee, with a
non-zero amount within the per-transaction limit, while not revoked. -/
theorem pay_ok_within_mandate (v v' : Vault) (s p a t : Nat) (h : pay v s p a t = .ok v') :
    s = v.agent ∧ v.revoked = false ∧ v.payeeLei p ≠ 0 ∧ 0 < a ∧ a ≤ v.perTxLimit := by
  unfold pay at h
  split at h; · cases h
  rename_i h1
  split at h; · cases h
  rename_i h2
  split at h; · cases h
  rename_i h3
  split at h; · cases h
  rename_i h4
  split at h; · cases h
  rename_i h5
  refine ⟨Classical.byContradiction h1, ?_, h3, Nat.pos_of_ne_zero h4, Nat.le_of_not_gt h5⟩
  simpa using h2

/-! ## The period limit is a sliding window

`wsum P τ log` is what was paid in the window `(τ - P, τ]`. The safety
property is: for every time τ, `wsum P τ log ≤ periodLimit`, where `log` is
every payment the contract ever accepted. -/

def inWin (P τ : Nat) (q : Nat × Nat) : Bool := decide (q.1 ≤ τ ∧ τ < q.1 + P)

def wsum (P τ : Nat) : List (Nat × Nat) → Nat
  | [] => 0
  | q :: qs => (if inWin P τ q then q.2 else 0) + wsum P τ qs

theorem wsum_append (P τ : Nat) (l1 l2 : List (Nat × Nat)) :
    wsum P τ (l1 ++ l2) = wsum P τ l1 + wsum P τ l2 := by
  induction l1 with
  | nil => simp [wsum]
  | cons q qs ih => simp only [List.cons_append, wsum, ih]; omega

theorem wsum_expired (P now : Nat) (l : List (Nat × Nat)) (h : ∀ q ∈ l, q.1 + P ≤ now) :
    wsum P now l = 0 := by
  induction l with
  | nil => rfl
  | cons q qs ih =>
    have hq := h q (by simp)
    have ih' := ih (fun x hx => h x (by simp [hx]))
    simp only [wsum, inWin, decide_eq_true_eq, ih']
    split <;> omega

theorem wsum_live (P now : Nat) (l : List (Nat × Nat)) (h : ∀ q ∈ l, q.1 ≤ now ∧ now < q.1 + P) :
    wsum P now l = sumAmt l := by
  induction l with
  | nil => rfl
  | cons q qs ih =>
    have hq := h q (by simp)
    have ih' := ih (fun x hx => h x (by simp [hx]))
    simp only [wsum, sumAmt, inWin, decide_eq_true_eq, ih']
    split <;> omega

/-- If nothing was paid after `now`, no later window holds more than the
window ending at `now`. -/
theorem wsum_le_at (P now τ : Nat) (l : List (Nat × Nat)) (h : ∀ q ∈ l, q.1 ≤ now)
    (hτ : now ≤ τ) : wsum P τ l ≤ wsum P now l := by
  induction l with
  | nil => exact Nat.le_refl _
  | cons q qs ih =>
    have hq := h q (by simp)
    have ih' := ih (fun x hx => h x (by simp [hx]))
    simp only [wsum, inWin, decide_eq_true_eq]
    split <;> split <;> omega

/-- Queue times are non-decreasing. -/
def sortedT : List (Nat × Nat) → Prop
  | [] => True
  | q :: qs => (∀ r ∈ qs, q.1 ≤ r.1) ∧ sortedT qs

theorem sortedT_append_right (l1 l2 : List (Nat × Nat)) (h : sortedT (l1 ++ l2)) : sortedT l2 := by
  induction l1 with
  | nil => exact h
  | cons q qs ih => exact ih h.2

theorem sortedT_snoc (l : List (Nat × Nat)) (t a : Nat) (hs : sortedT l) (ht : ∀ q ∈ l, q.1 ≤ t) :
    sortedT (l ++ [(t, a)]) := by
  induction l with
  | nil => simp [sortedT]
  | cons q qs ih =>
    refine ⟨?_, ih hs.2 (fun x hx => ht x (by simp [hx]))⟩
    intro r hr
    change r ∈ qs ++ [(t, a)] at hr
    simp only [List.mem_append, List.mem_singleton] at hr
    rcases hr with hr | hr
    · exact hs.1 r hr
    · subst hr; exact ht q (by simp)

/-- What pruning does to a sorted queue: it removes a prefix that has left
the window, and everything left is still inside it. -/
theorem prune_spec (P now : Nat) (l : List (Nat × Nat)) (hs : sortedT l) :
    ∃ pre, l = pre ++ prune P now l ∧ (∀ q ∈ pre, q.1 + P ≤ now) ∧
      (∀ q ∈ prune P now l, now < q.1 + P) := by
  induction l with
  | nil => exact ⟨[], rfl, by simp, by simp [prune]⟩
  | cons q qs ih =>
    by_cases hq : q.1 + P ≤ now
    · obtain ⟨pre, he, hpre, hlive⟩ := ih hs.2
      refine ⟨q :: pre, ?_, ?_, ?_⟩
      · simp only [prune, hq, ite_true, List.cons_append]; exact congrArg _ he
      · intro x hx
        simp only [List.mem_cons] at hx
        rcases hx with hx | hx
        · subst hx; exact hq
        · exact hpre x hx
      · simpa [prune, hq] using hlive
    · refine ⟨[], by simp [prune, hq], by simp, ?_⟩
      simp only [prune, hq, ite_false]
      intro x hx
      simp only [List.mem_cons] at hx
      rcases hx with hx | hx
      · subst hx; omega
      · have := hs.1 x hx; omega

/-- The invariant. `log` is every payment ever accepted (a ghost: the contract
deletes pruned entries), `clock` the latest block time seen.
* every accepted payment is at or before `clock`;
* the queue is what is left of `log` after dropping a prefix that has left
  the window as of `clock`;
* the queue is sorted by time;
* no window anywhere in time holds more than the period limit. -/
structure Inv (v : Vault) (log : List (Nat × Nat)) (clock : Nat) : Prop where
  times_le : ∀ q ∈ log, q.1 ≤ clock
  split : ∃ pre, log = pre ++ v.queue ∧ ∀ q ∈ pre, q.1 + v.periodSeconds ≤ clock
  sorted : sortedT v.queue
  bounded : ∀ τ, wsum v.periodSeconds τ log ≤ v.periodLimit

theorem inv_init (v : Vault) (hq : v.queue = []) : Inv v [] 0 :=
  ⟨by simp, ⟨[], by simp [hq], by simp⟩, by simp [hq, sortedT], fun _ => by simp [wsum]⟩

theorem Inv.advance {v : Vault} {log : List (Nat × Nat)} {c c' : Nat} (h : Inv v log c)
    (hc : c ≤ c') : Inv v log c' := by
  obtain ⟨pre, he, hpre⟩ := h.split
  exact ⟨fun q hq => Nat.le_trans (h.times_le q hq) hc,
    ⟨pre, he, fun q hq => Nat.le_trans (hpre q hq) hc⟩, h.sorted, h.bounded⟩

/-- **Main safety theorem.** A payment accepted at a time not before any
earlier block keeps the invariant: in particular, for every τ, what was paid
in `(τ - periodSeconds, τ]` stays within `periodLimit`. Needs
no assumption on `periodSeconds`; but with `periodSeconds = 0` every
window is empty and the property says nothing, which is why the constructor
rejects it (`InvalidMandate`). -/
theorem pay_preserves_inv (v v' : Vault) (log : List (Nat × Nat)) (clock s p a now : Nat)
    (hinv : Inv v log clock) (hnow : clock ≤ now)
    (h : pay v s p a now = .ok v') : Inv v' (log ++ [(now, a)]) now := by
  have hinv := hinv.advance hnow
  unfold pay at h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  rename_i hok
  split at h; · cases h
  split at h; · cases h
  cases h
  obtain ⟨pre, he, hpre⟩ := hinv.split
  obtain ⟨pre2, he2, hpre2, hlive⟩ := prune_spec v.periodSeconds now v.queue hinv.sorted
  have hlog : log = (pre ++ pre2) ++ prune v.periodSeconds now v.queue := by
    rw [he, List.append_assoc, ← he2]
  have hle : ∀ q ∈ log, q.1 ≤ now := hinv.times_le
  have hlive' : ∀ q ∈ prune v.periodSeconds now v.queue, q.1 ≤ now ∧ now < q.1 + v.periodSeconds :=
    fun q hq => ⟨hle q (by rw [hlog]; simp [hq]), hlive q hq⟩
  have hexp : ∀ q ∈ pre ++ pre2, q.1 + v.periodSeconds ≤ now := by
    intro q hq
    simp only [List.mem_append] at hq
    rcases hq with hq | hq
    · exact hpre q hq
    · exact hpre2 q hq
  -- what the window ending now held before this payment
  have hnowsum : wsum v.periodSeconds now log = sumAmt (prune v.periodSeconds now v.queue) := by
    rw [hlog, wsum_append, wsum_expired _ _ _ hexp, wsum_live _ _ _ hlive']; simp
  refine ⟨?_, ⟨pre ++ pre2, ?_, hexp⟩, ?_, ?_⟩
  · intro q hq
    simp only [List.mem_append, List.mem_singleton] at hq
    rcases hq with hq | hq
    · exact hle q hq
    · subst hq; exact Nat.le_refl _
  · simp only; rw [hlog, List.append_assoc]
  · simp only
    apply sortedT_snoc
    · exact sortedT_append_right _ _ (he2 ▸ hinv.sorted)
    · exact fun q hq => (hlive' q hq).1
  · intro τ
    simp only
    rw [wsum_append]
    by_cases hτ : τ < now
    · have : wsum v.periodSeconds τ [(now, a)] = 0 := by
        simp [wsum, inWin]; omega
      rw [this]; exact hinv.bounded τ
    · have h1 := wsum_le_at v.periodSeconds now τ log hle (by omega)
      have h2 : wsum v.periodSeconds τ [(now, a)] ≤ a := by
        simp only [wsum]; split <;> omega
      omega

/-- The same property in the words of the Supabase rule. `slidingOk` is the
sliding-window rule `supabase/migrations/20261211000000_mandate_enforcement.sql`
applies (line ~200: spend with `created_at > now() - period_seconds`), written
over a list of accepted `(time, amount)` payments: for each payment, the
amounts in the window ending at it, inclusive, stay within the limit.
Hand-translated from the SQL; the SQL also resets on each new mandate version,
which is not modelled. -/
def slidingOk (limit period : Nat) (ps : List (Nat × Nat)) : Bool :=
  ps.all fun p =>
    decide ((ps.filter (fun q => q.1 + period > p.1 && q.1 ≤ p.1)).foldl (· + ·.2) 0 ≤ limit)

theorem foldl_amt (acc : Nat) (l : List (Nat × Nat)) :
    l.foldl (· + ·.2) acc = acc + sumAmt l := by
  induction l generalizing acc with
  | nil => simp [sumAmt]
  | cons q qs ih => simp only [List.foldl_cons, sumAmt, ih]; omega

theorem sumAmt_filter_eq_wsum (P τ : Nat) (l : List (Nat × Nat)) :
    sumAmt (l.filter (fun q => q.1 + P > τ && q.1 ≤ τ)) = wsum P τ l := by
  induction l with
  | nil => rfl
  | cons q qs ih =>
    simp only [List.filter_cons, wsum, inWin, decide_eq_true_eq]
    by_cases h1 : q.1 ≤ τ <;> by_cases h2 : τ < q.1 + P <;> simp [h1, h2, sumAmt, ih]

theorem inv_satisfies_sql_rule (v : Vault) (log : List (Nat × Nat)) (c : Nat) (h : Inv v log c) :
    slidingOk v.periodLimit v.periodSeconds log = true := by
  unfold slidingOk
  rw [List.all_eq_true]
  intro p _
  rw [foldl_amt, Nat.zero_add, sumAmt_filter_eq_wsum]
  simpa using h.bounded p.1

/-! ### The old boundary double spend is rejected

With a 1-day period and a 100-unit limit, the old tumbling window accepted
100 one second before the window ended and 100 again one second later. The
fixed contract accepts the first and rejects the second as `overPeriod`. -/
def demo : Vault :=
  { agent := 1, perTxLimit := 100, periodLimit := 100, periodSeconds := 86400,
    revoked := false, payeeLei := fun p => if p = 7 then 42 else 0,
    queue := [], balance := 1000 }

def twoPayments : Except Err Vault := do
  let v ← pay demo 1 7 100 86399
  pay v 1 7 100 86400

def errOf : Except Err Vault → Option Err
  | .error e => some e
  | .ok _ => none

theorem boundary_double_spend_rejected :
    (pay demo 1 7 100 86399).isOk = true ∧ errOf twoPayments = some .overPeriod := by
  decide

/-- One second after the first payment leaves the window, the full limit is
available again: the limit is a sliding window, not a lifetime cap. -/
theorem allowance_returns_after_window :
    (do let v ← pay demo 1 7 100 86399; pay v 1 7 100 (86399 + 86400)).isOk = true := by
  decide

/-! ## Revocation and recovery

`MandateVault.sol` has four state-changing entry points: `approvePayee`,
`revoke`, `withdraw`, `pay` (plus `receive`, inflow only). -/

/-- After `revoke`, every agent payment fails. Revocation is permanent: there
is no un-revoke. -/
theorem revoked_blocks_all (v : Vault) (s p a t : Nat) :
    ∃ e, pay (revoke v) s p a t = .error e := by
  unfold pay revoke
  by_cases h1 : s ≠ v.agent
  · exact ⟨.notAgent, by simp [h1]⟩
  · exact ⟨.revoked, by simp [h1]⟩

inductive Call where
  | approvePayee (sender payee lei : Nat)
  | revokeC (sender : Nat)
  | withdrawC (sender amount : Nat)
  | payC (sender payee amount now : Nat)

/-- Run one call; failed calls change nothing. `principal` is fixed. -/
def step (principal : Nat) (v : Vault) : Call → Vault
  | .approvePayee s p l =>
      if s = principal then { v with payeeLei := fun q => if q = p then l else v.payeeLei q } else v
  | .revokeC s => if s = principal then revoke v else v
  | .withdrawC s a =>
      match withdraw principal v s a with
      | .ok v' => v'
      | .error _ => v
  | .payC s p a t =>
      match pay v s p a t with
      | .ok v' => v'
      | .error _ => v

/-- **The fix for the lock.** After revoking, the principal can take out the
whole balance in one call. -/
theorem principal_recovers_after_revoke (pr : Nat) (v : Vault) :
    (step pr (revoke v) (.withdrawC pr (revoke v).balance)).balance = 0 := by
  simp [step, withdraw]

/-- After revocation, the only call that moves value out of the vault is the
principal's own `withdraw`. A compromised agent key can do nothing. -/
theorem after_revoke_only_principal_moves_value (pr : Nat) (v : Vault) (c : Call)
    (hr : v.revoked = true) (hdec : (step pr v c).balance < v.balance) :
    ∃ a, c = .withdrawC pr a := by
  cases c with
  | approvePayee s p l => by_cases hs : s = pr <;> simp [step, hs] at hdec
  | revokeC s => by_cases hs : s = pr <;> simp [step, hs, revoke] at hdec
  | withdrawC s a =>
    by_cases hs : s = pr
    · exact ⟨a, by rw [hs]⟩
    · simp [step, withdraw, hs] at hdec
  | payC s p a t =>
    have : ∃ e, pay v s p a t = .error e := by
      unfold pay
      by_cases h1 : s ≠ v.agent
      · exact ⟨.notAgent, by simp [h1]⟩
      · exact ⟨.revoked, by simp [h1, hr]⟩
    obtain ⟨e, he⟩ := this
    simp [step, he] at hdec

/-! ## End to end: any call sequence from a fresh vault -/

/-- Run one call and record accepted payments in a ghost log. -/
def stepL (pr : Nat) (st : Vault × List (Nat × Nat)) (c : Call) : Vault × List (Nat × Nat) :=
  match c with
  | .payC s p a t =>
      match pay st.1 s p a t with
      | .ok v' => (v', st.2 ++ [(t, a)])
      | .error _ => st
  | c => (step pr st.1 c, st.2)

def runL (pr : Nat) (st : Vault × List (Nat × Nat)) (cs : List Call) : Vault × List (Nat × Nat) :=
  cs.foldl (stepL pr) st

/-- Block timestamps never go backwards. Only `pay` reads the clock. -/
def timesFrom : Nat → List Call → Prop
  | _, [] => True
  | t, .payC _ _ _ now :: cs => t ≤ now ∧ timesFrom now cs
  | t, _ :: cs => timesFrom t cs

theorem Inv.congr {v w : Vault} {log : List (Nat × Nat)} {c : Nat} (h : Inv v log c)
    (hq : w.queue = v.queue) (hp : w.periodSeconds = v.periodSeconds)
    (hl : w.periodLimit = v.periodLimit) : Inv w log c := by
  obtain ⟨pre, he, hpre⟩ := h.split
  exact ⟨h.times_le, ⟨pre, hq ▸ he, hp ▸ hpre⟩, hq ▸ h.sorted, hp ▸ hl ▸ h.bounded⟩

/-- `approvePayee`, `revoke` and `withdraw` never touch the queue or the limits. -/
theorem step_keeps_window (pr : Nat) (v : Vault) (c : Call) (hc : ∀ s p a t, c ≠ .payC s p a t) :
    (step pr v c).queue = v.queue ∧ (step pr v c).periodSeconds = v.periodSeconds ∧
      (step pr v c).periodLimit = v.periodLimit := by
  cases c with
  | approvePayee s p l => by_cases hs : s = pr <;> simp [step, hs]
  | revokeC s => by_cases hs : s = pr <;> simp [step, hs, revoke]
  | withdrawC s a =>
    unfold step withdraw
    by_cases hs : s ≠ pr
    · simp [hs]
    · by_cases ha : a > v.balance <;> simp [hs, ha]
  | payC s p a t => exact absurd rfl (hc s p a t)

/-- **The period limit holds for every reachable state.** Start from a fresh
vault (empty queue), run any sequence of calls by anyone, with block times
that never go backwards: every window of length `periodSeconds` holds at
most `periodLimit` of accepted payments, and the payment log passes the
Supabase sliding-window rule. -/
theorem run_respects_period_limit (pr : Nat) (v : Vault) (log : List (Nat × Nat)) (clock : Nat)
    (cs : List Call) (hinv : Inv v log clock) (ht : timesFrom clock cs) :
    (∀ τ, wsum v.periodSeconds τ (runL pr (v, log) cs).2 ≤ v.periodLimit) ∧
    slidingOk v.periodLimit v.periodSeconds (runL pr (v, log) cs).2 = true := by
  induction cs generalizing v log clock with
  | nil => exact ⟨hinv.bounded, inv_satisfies_sql_rule v log clock hinv⟩
  | cons c rest ih =>
    simp only [runL, List.foldl_cons] at ih ⊢
    cases c with
    | payC s p a t =>
      have ⟨hct, hrest⟩ : clock ≤ t ∧ timesFrom t rest := ht
      cases hpay : pay v s p a t with
      | error e =>
        have := ih v log t (hinv.advance hct) hrest
        simpa [stepL, hpay] using this
      | ok v' =>
        have hinv' := pay_preserves_inv v v' log clock s p a t hinv hct hpay
        have hsame : v'.periodSeconds = v.periodSeconds ∧ v'.periodLimit = v.periodLimit := by
          unfold pay at hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          split at hpay; · cases hpay
          cases hpay; exact ⟨rfl, rfl⟩
        have := ih v' (log ++ [(t, a)]) t hinv' hrest
        simp only [stepL, hpay]
        rw [← hsame.1, ← hsame.2]
        exact this
    | approvePayee s p l =>
      have hk := step_keeps_window pr v (.approvePayee s p l) (by intros; simp)
      have := ih _ log clock (hinv.congr hk.1 hk.2.1 hk.2.2) ht
      simp only [stepL]; rw [← hk.2.1, ← hk.2.2]; exact this
    | revokeC s =>
      have hk := step_keeps_window pr v (.revokeC s) (by intros; simp)
      have := ih _ log clock (hinv.congr hk.1 hk.2.1 hk.2.2) ht
      simp only [stepL]; rw [← hk.2.1, ← hk.2.2]; exact this
    | withdrawC s a =>
      have hk := step_keeps_window pr v (.withdrawC s a) (by intros; simp)
      have := ih _ log clock (hinv.congr hk.1 hk.2.1 hk.2.2) ht
      simp only [stepL]; rw [← hk.2.1, ← hk.2.2]; exact this

/-- The fresh-vault case, as deployed. -/
theorem fresh_vault_respects_period_limit (pr : Nat) (v : Vault) (hq : v.queue = [])
    (cs : List Call) (ht : timesFrom 0 cs) :
    (∀ τ, wsum v.periodSeconds τ (runL pr (v, []) cs).2 ≤ v.periodLimit) ∧
    slidingOk v.periodLimit v.periodSeconds (runL pr (v, []) cs).2 = true :=
  run_respects_period_limit pr v [] 0 cs (inv_init v hq) ht

/-! ## Bridge to Reg E (only if Reg E applies, which is assumed)

`revoke()` changes contract state. It is not notice to the consumer's
financial institution under §1005.2(m)(1). So in the Reg E model, an agent the
consumer furnished with access stays outside "unauthorized" after an on-chain
revoke unless the institution is separately notified. -/
theorem onchain_revoke_is_not_regE_notice (i : Disola.US.RegE.Initiation)
    (hf : i.furnishedByConsumer = true) (hn : i.notifiedInstitution = false) :
    Disola.US.RegE.unauthorized i = false :=
  Disola.US.RegE.furnished_not_notified_not_unauthorized i hf hn

end Disola.Contract
