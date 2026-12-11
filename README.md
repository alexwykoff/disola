# disola

**Your AI agent has a mandate. It can't spend outside it, even when it's compromised.**

Built from scratch in 90 minutes at Supabase Builder Day Austin (2026-12-10). Testnet-only demo.

## What it does
A principal (a company treasury) grants an AI agent a **mandate**: per-transaction and per-day limits, allowed assets and chains, approved payees identified by **LEI**, an expiry, and revocation. The agent proposes payments. The mandate decides.

Enforcement happens in two places, with the same rules:

1. **Supabase / Postgres (the app).** The agent never touches tables. RLS is enabled on every table with **no policies**, and table privileges are revoked from `anon` and `authenticated`. The only way in is three `SECURITY DEFINER` RPCs (`submit_intent`, `revoke_mandate`, `agent_view`, plus `reset_demo`). `submit_intent` locks the mandate row (so concurrent intents can't double-spend the daily limit), collects every violated rule, and records the accept or reject in an **append-only, hash-chained audit log**. Triggers refuse UPDATE, DELETE and TRUNCATE.
2. **Onchain (`contracts/MandateVault.sol`).** A vault on **Arc testnet** and **Monad testnet** holds the principal's funds. The agent key can call `pay()`, and the contract reverts on any breach of the mandate.

## Real vs stubbed (read this)
| | Status |
|---|---|
| Supabase mandate enforcement, audit log, RLS | **Real**, live on Supabase project `disola` |
| Settlement after a Supabase "accepted" | **Stub**: `settlement_status = 'stub_pending'`. No funds move from the web page. |
| MandateVault on Arc + Monad testnets | **Real testnet txs**, sent by `contracts/deploy.mjs` from a throwaway key, not by the page |
| Agent auth | Demo keys passed as RPC args (`demo-agent-key`, `demo-admin-key`), **public on purpose** so voters can try revoke and reset. In production this would be Supabase Auth with RLS policies on `auth.uid()`. |
| DB mandate and contract mandate | Configured separately, so they can drift. Compiling one mandate into both is the next step. |
| Not built | EIP-712 signed intents, CCTP cross-chain settlement, MetaMask delegation caveats, Cedar policies, solvers, zk credentials |

Demo simplification: `reset_demo` issues a new mandate version, and period spend is counted per version, so a reset starts a fresh day. A real system would not reset spend on re-issue.

## Onchain demo transactions
Limits on the vaults: 1 native unit per tx, 2 per day (Arc native gas is USDC; Monad is MON).

**arc-testnet** — vault [`0xfd30ccf33cdee023cbd11caa71353c5152d93602`](https://explorer.testnet.arc.io/address/0xfd30ccf33cdee023cbd11caa71353c5152d93602)

- success: [deploy (principal funds vault 2.5)](https://explorer.testnet.arc.io/tx/0xa0257f293caa661408a88a40da9c2d5382b45a6d7833a7cd9ceb7cbe089a0dbf)
- success: [principal approves payee Globex (LEI 5493001KJTIIGC8Y1R12)](https://explorer.testnet.arc.io/tx/0xfef2430891464002d58d3b6b98761a5664b8f51cd9aedb7dd2cddb8a0aef9401)
- success: [principal funds agent gas](https://explorer.testnet.arc.io/tx/0x782177047cecdb8aac66367a4314891b4ed19ba23cce07d26a6918b57f087bcf)
- success: [agent pays Globex 0.5: within mandate](https://explorer.testnet.arc.io/tx/0x2601f015b18424bcc0a4513ac9d9944726d65e1e20d9826dec817b624e08287d)
- reverted: [agent pays Globex 1.5: over per-tx limit, reverts (OverPerTx)](https://explorer.testnet.arc.io/tx/0x7f993bdd09f55a03a51cb7df141c9efe6adf8f195fe8f4d7a89a8b497f284f13)
- reverted: [compromised agent pays attacker: payee not approved, reverts](https://explorer.testnet.arc.io/tx/0x78b5edce649995b3c66e4962cd0f753edb6471ac0e47cb267d67185e8d6b5c40)

**monad-testnet** — vault [`0xfd30ccf33cdee023cbd11caa71353c5152d93602`](https://testnet.monadvision.com/address/0xfd30ccf33cdee023cbd11caa71353c5152d93602)

- success: [agent pays Globex 0.5: within mandate](https://testnet.monadvision.com/tx/0xee53302c83cd15521b6c19960d6b850339b8ae1e3583289375e164b4d449466d)
- reverted: [agent pays Globex 1.5: over per-tx limit, reverts (OverPerTx)](https://testnet.monadvision.com/tx/0x7acf7c7d2d5da32f0327b4a30fccb6f3fffd9673121082f41d1dd5aad8746ff6)
- reverted: [compromised agent pays attacker: payee not approved, reverts](https://testnet.monadvision.com/tx/0xabcc347405be3d68a36a5a8a99c2b203a5f6807ab9d3e1049ae8fc2ea573cd2b)

## Layout
- `supabase/migrations/…_mandate_enforcement.sql`: schema, RLS, RPCs, audit chain
- `supabase/seed.sql`: demo org, agent, counterparties, mandate
- `supabase/tests/scenario.sql`: scenario test (run in CI against Postgres 17)
- `contracts/MandateVault.sol`, `compile.js`, `deploy.mjs`, `deployments.json`
- `web/`: static page (supabase-js from jsDelivr, pinned 2.120.0). Deployed by Vercel on push.
- `docs/research.md`, `docs/plan.md`: the workflow notes this was built from

## Run it yourself
```sh
psql "$DB_URL" -f supabase/migrations/20261211000000_mandate_enforcement.sql -f supabase/seed.sql
# then put your project URL + publishable key in web/config.js and serve web/
```
Never put a `service_role` or secret key in `web/`.

## Not audited. Testnet only. Do not use with real funds.
