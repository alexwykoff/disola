# plan-landing.md: landing page + live dashboard

Phases 1–2 for the new ask. **Do not implement yet.** Annotate or reply "ok".

## Research (done)
Sources: the project's landscape brief (2026-12-10) and OSS survey. Only claims those support go on the page, each with its source and date. Items they mark unverified stay off.

## Routes (same Vercel project, same URL)
- `/`: landing page (new)
- `/demo`: the current page, moved here unchanged
- `/dashboard`: live view of Supabase data (new)

## Landing page: sections and the claims each one uses
1. **Hero.** "A prompt expresses intent. It does not enforce authority." Quote from J.P. Morgan Payments, 2026-09-29, attributed. CTA buttons: Try the demo, Live dashboard, Source.
2. **The gap.** Banks are testing agents on tokenized money: HSBC testnet micropayments (2026-10-09), J.P. Morgan / Hyundai Card on Kinexys (2026-11-18, simulated, no live value). These are pilots. They show the controls being designed now: a machine-readable mandate, a policy engine the agent can't bypass, and an immutable per-decision audit record. What doesn't ship for crypto today is *bounds plus a per-action, reviewable reason*, or *one mandate that holds across chains*.
3. **Why it matters: real failures.** Bankr, about $155–174k lost to manipulated AI output treated as an authorized order, with no keys compromised (2026-05-13). Lobstar Wilde sent about 52M tokens instead of about 52k, a failure a per-transfer cap would have stopped (2026-02-22).
4. **The approach.** Three boxes, with honesty labels:
   - *Declarative intent*: the agent proposes a typed intent (payee LEI, amount, asset, chain, deadline, invoice hash) instead of a transaction. **In the demo: yes** (Supabase `submit_intent`). Signed EIP-712: **not yet**.
   - *Solvers*: compete to fill the intent within its bounds. **Not in the demo.** The research is sceptical here: solvers are already bounded by signed orders, and order flow sits with CoW, UniswapX and NEAR Intents. Shown as design only.
   - *Smart contracts*: enforce the mandate where the money is, so a compromised agent reverts. **In the demo: yes**, MandateVault on Arc + Monad testnets.
5. **What a mandate can't do.** It can't make a counterparty honest, so the residual risk is underwriting, not rules. Cross-chain revocation needs a shared source of truth. This is one short block, because honesty is part of the pitch.
6. **Footer.** Built in 90 minutes at Supabase Builder Day, testnet only, not audited.

## Dashboard (`/dashboard`)
- New RPC `dashboard_view()`, SECURITY DEFINER and read-only, returning: counts of accepted and rejected, rejections by reason, current mandate state, spend this period vs limit, and the last 50 audit rows with a hash-chain-valid flag. No keys needed, because nothing in it is sensitive demo data.
- Page polls it every 3s (cheaper than wiring Realtime through RLS-with-no-policies). Tiles plus a reason bar chart (CSS bars) plus a live audit feed plus onchain tx links.
- Migration `20261211010000_dashboard_view.sql`. I apply it via the Supabase connector (you OK'd me running SQL) and test it locally first.

## Order and commits (small, pushed each step)
1. Move the current page to `/demo/` and deploy. 2. Landing page and deploy. 3. Dashboard RPC, then the page, then deploy.

## Not doing
No new claims beyond the research, no fake metrics, no solver UI.
