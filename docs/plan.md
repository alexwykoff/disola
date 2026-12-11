# plan.md — disola: "the agent tried to pay, the mandate said no"

Phase 2. **Do not implement yet.** Annotate inline (e.g. `> NOTE: ...`) or reply in the thread.
Deadline 7:50 PM CT. Target: submit by **7:30 PM**.

## What a voter sees in 10 seconds
One page, `disola`: *"Your AI agent has a mandate. It cannot exceed it, even when it's compromised."*
- Left: the mandate (1,000 USDC per tx, 2,500 per day, USDC only, Arc + Monad testnets, approved payees by LEI).
- Buttons: **Pay Globex 400** (accepted) · **Pay Globex 1,500** (over per-tx limit) · **Pay unknown LEI** · **Compromised agent: drain 10,000 to attacker** · **Revoke mandate** · then retry → rejected.
- Right: the live audit log from Supabase (hash-chained, append-only), with accept/reject reasons.
- Bottom: "Same rules enforced onchain". Shows `MandateVault` addresses on Arc and Monad testnets, plus explorer links to one accepted payment and one **reverted** over-limit attempt on each chain.
- Banner: *Testnet only. Settlement from the Supabase path is stubbed. Onchain demo txs were sent by a script, not by this page.*

## 1. Supabase (the entry; required)
Files: `supabase/migrations/20261211000000_mandate_enforcement.sql` (draft already on branch), `supabase/seed.sql`.
- Tables: `orgs`, `agents`, `counterparties` (LEI regex, per-chain address), `mandates` (versioned; limits, assets, chains, expiry, `revoked_at`), `intents`, `audit_log` (hash chain, triggers block UPDATE/DELETE/TRUNCATE).
- RLS **enabled on all tables with no policies**. Table privileges revoked from `anon`/`authenticated`. Clients reach data only through three `SECURITY DEFINER` functions with `search_path = ''`:
  ```sql
  submit_intent(p_agent_key, p_payee_lei, p_chain, p_asset, p_amount, p_deadline, p_invoice_hash) returns jsonb
  revoke_mandate(p_admin_key, p_agent_id) returns jsonb
  agent_view(p_agent_key) returns jsonb   -- mandate, counterparties, last 50 audit rows
  ```
- `submit_intent` locks the latest mandate row `FOR UPDATE` (no double-spend of the period limit under concurrency), collects *all* failure reasons, writes the intent + audit row either way.
- Demo keys `demo-agent-key` / `demo-admin-key` are stored as sha256 and **published in the README on purpose** (anyone voting can press Revoke). Add a `reset_demo(p_admin_key)` that clears intents and un-revokes, so the demo survives voters. *(new; not in draft)*
- Test: apply to local Postgres 16 with `anon`/`authenticated` stub roles, run a scripted scenario (accept, over-tx, over-period, unknown LEI, unapproved LEI, wrong asset, revoked, audit UPDATE blocked, direct `select` as anon denied).
- **You** paste the migration + seed into the Supabase SQL editor for project `disola`. I never run SQL against it. I need the **Project URL** and **publishable/anon key** (public by design) for the page.

## 2. Onchain (Arc + Monad testnets only)
File: `contracts/MandateVault.sol`, compiled with solc 0.8.28 (solc-js), deployed with viem from the throwaway key `0x713e…4C8b`.
```solidity
contract MandateVault {
  address public immutable principal; address public agent;
  uint256 public perTxLimit; uint256 public periodLimit; uint64 public periodSeconds;
  uint64 public periodStart; uint256 public spentInPeriod; bool public revoked;
  mapping(address => bytes20) public payeeLei;          // 0 = not approved
  error NotAgent(); error Revoked(); error PayeeNotApproved(); error OverPerTx(); error OverPeriod();
  event Paid(address indexed payee, bytes20 lei, uint256 amount, bytes32 invoiceHash);
  function pay(address payable payee, uint256 amount, bytes32 invoiceHash) external; // checks then native transfer
  function approvePayee(address, bytes20 lei) external;  // principal only
  function revoke() external;                            // principal only
  receive() external payable;
}
```
- Holds **native** testnet gas (USDC on Arc, MON on Monad). No ERC-20, no CCTP, no delegation framework.
- Principal = deployer key. Agent = second throwaway key, funded with dust by the deployer.
- Script per chain: deploy → fund vault 2 units → approve payee → agent `pay(0.5)` ✓ → agent `pay(1.5)` with fixed gas so the **revert lands onchain** (`OverPerTx`) → record tx hashes to `contracts/deployments.json`.
- Limits scaled to testnet balances: per-tx 1, period 2 (units of native token).

## 3. Page
File: `web/index.html`, a single file using supabase-js from a CDN. No build step.
- Calls the three RPCs with the demo keys and renders the audit log. Reads `deployments.json` (inlined at build) for explorer links.

## 4. Hosting
- **Cloudflare Workers static assets** through the connector (my pick). Fallback: GitHub Pages from `/web`, which needs the repo public.
- **The repo must be public at submit.** Making it public is your call, and it's your click.

## 5. README
What it is, what's real vs stubbed, demo keys, how to apply the migration, testnet addresses, and the "not built" list (CCTP, delegation, EIP-712, Cedar, solvers).

## 6. After submit (optional)
Dreambase: you add the custom connector in claude.ai, and then we run the audit. Secret scan: re-run over the final repo.

## Trade-offs, stated plainly
- Agent keys passed as function args, not Supabase Auth. Faster to build, but it's not how you'd ship it. Real version: Supabase Auth plus RLS policies keyed to `auth.uid()`.
- Two enforcement points (DB and contract) with duplicated rules. They can drift. The design doc's answer (compile one mandate into both) is not built.
- Publishing demo keys lets voters revoke the mandate. That's why `reset_demo` exists.
- Native-token vault ≠ USDC ERC-20 flows. On Arc the native token *is* USDC, so it's close there. On Monad it's MON.

## Time budget (from approval)
SQL finish + local test 12m · contract + deploy both chains 15m · page 12m · host 8m · README 5m → ~52m. **It doesn't fit if approval comes after ~6:55 PM.** If we're late, cut onchain to Arc only.
