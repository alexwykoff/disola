import Disola.Source
import Disola.US.RegE

/-!
# A model of `contracts/MandateVault.sol` `pay()`, and what it does and does not guarantee

Hand-translated from the Solidity source; nothing extracts or checks the
correspondence mechanically. Values are `Nat`: Solidity 0.8 reverts on
overflow, so an overflowing call is a revert in both. The `uint64` cast of
`block.timestamp` is ignored. Reentrancy is not modelled (state is written
before the external call, which helps, but this file does not prove anything
about it). The ETH transfer itself (`TransferFailed`) is not modelled.
-/

namespace Disola.Contract

structure Vault where
  agent : Nat
  perTxLimit : Nat
  periodLimit : Nat
  periodSeconds : Nat
  periodStart : Nat
  spentInPeriod : Nat
  revoked : Bool
  /-- payee ↦ LEI, 0 = not approved. -/
  payeeLei : Nat → Nat

inductive Err where
  | notAgent | revoked | payeeNotApproved | overPerTx | overPeriod
  deriving DecidableEq, Repr

/-- The window reset at the top of `pay`: if the period has elapsed, start a
new one now with nothing spent. -/
def roll (v : Vault) (now : Nat) : Vault :=
  if now ≥ v.periodStart + v.periodSeconds
  then { v with periodStart := now, spentInPeriod := 0 } else v

theorem roll_periodLimit (v : Vault) (t : Nat) : (roll v t).periodLimit = v.periodLimit := by
  unfold roll; split <;> rfl

/-- `pay(payee, amount, _)` called by `sender` at time `now`. Mirrors the
order of checks in the Solidity source. -/
def pay (v : Vault) (sender payee amount now : Nat) : Except Err Vault :=
  if sender ≠ v.agent then .error .notAgent
  else if v.revoked then .error .revoked
  else if v.payeeLei payee = 0 then .error .payeeNotApproved
  else if amount > v.perTxLimit then .error .overPerTx
  else
    let v1 := roll v now
    if v1.spentInPeriod + amount > v1.periodLimit then .error .overPeriod
    else .ok { v1 with spentInPeriod := v1.spentInPeriod + amount }

def revoke (v : Vault) : Vault := { v with revoked := true }

/-- Every successful payment came from the agent, to an approved payee, within
the per-transaction limit, while not revoked. -/
theorem pay_ok_within_mandate (v v' : Vault) (s p a t : Nat) (h : pay v s p a t = .ok v') :
    s = v.agent ∧ v.revoked = false ∧ v.payeeLei p ≠ 0 ∧ a ≤ v.perTxLimit := by
  unfold pay at h
  split at h; · cases h
  rename_i h1
  split at h; · cases h
  rename_i h2
  split at h; · cases h
  rename_i h3
  split at h; · cases h
  rename_i h4
  refine ⟨Classical.byContradiction h1, ?_, h3, Nat.le_of_not_gt h4⟩
  simpa using h2

/-- The bookkeeping invariant: `spentInPeriod ≤ periodLimit` is preserved. -/
theorem pay_preserves_period_invariant (v v' : Vault) (s p a t : Nat)
    (h : pay v s p a t = .ok v') : v'.spentInPeriod ≤ v'.periodLimit := by
  unfold pay at h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  split at h; · cases h
  by_cases hc : (roll v t).spentInPeriod + a > (roll v t).periodLimit
  · simp [hc] at h
  · simp [hc] at h
    subst h
    simp only
    omega

/-- Revocation is permanent: there is no un-revoke, and after `revoke` every
payment fails. -/
theorem revoked_blocks_all (v : Vault) (s p a t : Nat) :
    ∃ e, pay (revoke v) s p a t = .error e := by
  unfold pay revoke
  by_cases h1 : s ≠ v.agent
  · exact ⟨.notAgent, by simp [h1]⟩
  · exact ⟨.revoked, by simp [h1]⟩

/-- **Finding: the period limit is a tumbling window, not a rolling one.** The
contract comment says "rolling period limit". With a 1-day period and a
100-unit limit, the agent can pay 100 one second before the window ends and
100 again one second later: 200 within two seconds. Machine-checked by
evaluation. -/
def demo : Vault :=
  { agent := 1, perTxLimit := 100, periodLimit := 100, periodSeconds := 86400,
    periodStart := 0, spentInPeriod := 0, revoked := false,
    payeeLei := fun p => if p = 7 then 42 else 0 }

def twoPayments : Except Err Vault := do
  let v ← pay demo 1 7 100 86399
  pay v 1 7 100 86400

theorem tumbling_window_allows_double_spend_in_two_seconds :
    (twoPayments.toOption.map (·.spentInPeriod)) = some 100 ∧
    (pay demo 1 7 100 86399).isOk = true ∧ twoPayments.isOk = true := by
  decide

/-- The sliding-window rule `supabase/migrations/20261211000000_mandate_enforcement.sql`
applies (line ~200: spend with `created_at > now() - period_seconds`), written
over a list of accepted `(time, amount)` payments: for each payment, the
amounts in the window ending at it, inclusive, stay within the limit.
Hand-translated from the SQL; the SQL also resets on each new mandate version,
which is not modelled. -/
def slidingOk (limit period : Nat) (ps : List (Nat × Nat)) : Bool :=
  ps.all fun p =>
    decide ((ps.filter (fun q => q.1 + period > p.1 && q.1 ≤ p.1)).foldl (· + ·.2) 0 ≤ limit)

/-- **The contract and the database disagree.** The two payments the contract
accepts above break the database's sliding-window rule. -/
theorem contract_trace_violates_sql_rule :
    twoPayments.isOk = true ∧ slidingOk 100 86400 [(86399, 100), (86400, 100)] = false := by
  decide

/-! ## Bridge to Reg E (only if Reg E applies, which is assumed)

`revoke()` changes contract state. It is not notice to the consumer's
financial institution under §1005.2(m)(1). So in the Reg E model, an agent the
consumer furnished with access stays outside "unauthorized" after an on-chain
revoke unless the institution is separately notified. -/
theorem onchain_revoke_is_not_regE_notice (i : Disola.US.RegE.Initiation)
    (hf : i.furnishedByConsumer = true) (hn : i.notifiedInstitution = false) :
    Disola.US.RegE.unauthorized i = false :=
  Disola.US.RegE.furnished_not_notified_not_unauthorized i hf hn

/-! ## No way out after revocation

`MandateVault.sol` has exactly three state-changing entry points:
`approvePayee`, `revoke`, `pay` (plus `receive`, inflow only). There is no
withdraw for the principal and no un-revoke. So after `revoke()` the
balance can never leave the contract. -/

inductive Call where
  | approvePayee (sender payee lei : Nat)
  | revokeC (sender : Nat)
  | payC (sender payee amount now : Nat)

/-- Run one call, accumulating the amount paid out. `principal` is fixed. -/
def step (principal : Nat) (st : Vault × Nat) : Call → Vault × Nat
  | .approvePayee s p l =>
      if s = principal then ({ st.1 with payeeLei := fun q => if q = p then l else st.1.payeeLei q }, st.2) else st
  | .revokeC s => if s = principal then (revoke st.1, st.2) else st
  | .payC s p a t =>
      match pay st.1 s p a t with
      | .ok v' => (v', st.2 + a)
      | .error _ => st

def run (principal : Nat) (st : Vault × Nat) (cs : List Call) : Vault × Nat := cs.foldl (step principal) st

theorem step_keeps_revoked (pr : Nat) (st : Vault × Nat) (c : Call) (h : st.1.revoked = true) :
    (step pr st c).1.revoked = true ∧ (step pr st c).2 = st.2 := by
  cases c with
  | approvePayee s p l => by_cases hs : s = pr <;> simp [step, hs, h]
  | revokeC s => by_cases hs : s = pr <;> simp [step, hs, h, revoke]
  | payC s p a t =>
    unfold step
    have : ∃ e, pay st.1 s p a t = .error e := by
      unfold pay
      by_cases h1 : s ≠ st.1.agent
      · exact ⟨.notAgent, by simp [h1]⟩
      · exact ⟨.revoked, by simp [h1, h]⟩
    obtain ⟨e, he⟩ := this
    simp [he, h]

/-- After revocation, no sequence of calls by anyone moves any value out. If
the principal revokes to stop a compromised agent, the remaining balance is
locked in the contract permanently. That is a defect in the contract, not a
legal finding; it also means the principal cannot move the funds without the
agent at any time, which bears on who "controls" them (see the OCC custody
control test in `Disola.US.OCCStablecoin`). -/
theorem funds_locked_after_revoke (pr : Nat) (st : Vault × Nat) (cs : List Call)
    (h : st.1.revoked = true) : (run pr st cs).2 = st.2 := by
  induction cs generalizing st with
  | nil => rfl
  | cons c rest ih =>
    simp only [run, List.foldl_cons]
    have ⟨h1, h2⟩ := step_keeps_revoked pr st c h
    have := ih (step pr st c) h1
    simp only [run] at this
    rw [this, h2]

end Disola.Contract
