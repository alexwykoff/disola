# research.md — disola, Supabase Builder Day Austin

Written 2026-12-10 ~6:40 PM CT. Phase 1 of annotated-dev-workflow. Nothing below is implemented yet, except where flagged under "Process violation".

## Process violation (own it)
Before you invoked this workflow I had already drafted `supabase/migrations/20261211000000_mandate_enforcement.sql` and `supabase/seed.sql` (uncommitted, not run against any Supabase project; local Postgres 16 is running in the container but the files have not been applied there either) and generated a throwaway testnet deployer key outside the repo. I'm treating the SQL as a draft to be reviewed in plan.md, not as implementation.

## Repo
- `alexwykoff/disola`: private, created 2026-12-10 18:26 CT, one commit, `README.md` = `# disola`. No code, no `.env`, no secrets. The secret-key scan (hackathon prompt step 5) found nothing because the repo is empty.
- Branch for this work: `claude/project-thread-qx2dr5`.

## Hackathon constraints (source: supabase.com/builderday/city/austin, read 2026-12-10 via summarizer, unverified against /builderday/rules)
- "Start from scratch and build a functional app with Supabase."
- Submit **public GitHub repo + deployed app link** before minute 90. Austin window is 18:20–19:50 CT, so **hard deadline 7:50 PM CT**.
- No video required. Judging is by attendee votes (1 pt) and scout votes (5 pts), and votes accrue while live, so **submitting earlier is better**.
- One entry. You can delete and resubmit until minute 90, but that resets votes.
- Dreambase is **not mentioned** on the page. Its prompt is a separate launch-readiness ask, not an entry requirement.

## Supabase
- No project exists yet that I know of. alex has to create one or name one. I will not run SQL against it. alex pastes the migration into the SQL editor.
- What's available to me: local Postgres 16 (for testing the migration with `anon`/`authenticated` role stubs), npm, viem, solc 0.8.28 (solc-js). No Supabase CLI, no Docker daemon.
- Client: `@supabase/supabase-js` via CDN, anon key in the page. The anon key is public by design. The service_role key must never appear in the repo or the page.

## Dreambase (source: dreambase.com/docs/dreambase-mcp, retrieved 2026-12-10)
- Remote MCP `https://app.dreambase.com/mcp`, Streamable HTTP, OAuth through a browser sign-in.
- claude.ai path: Customize → Connectors → Add custom connector → URL above → Connect → Authorize.
- Documented tools: whoami, list_workspaces, list_connections, list/get/create_health_report, request_connector_connection, datasets, skills. **The hackathon prompt names `validate_engineering_alert`, "grade" and budget triggers, and none of these appear in the docs tool list.** Unverified. They may be newer or plugin-only.
- From this container: `app.dreambase.com` is now on the allowlist, but the OAuth sign-in needs alex's browser, and a connector added mid-session may not reach this session. Realistically, it's a post-submit step.

## Monad testnet (source: live RPC call + alex's mallbucks repo summary)
- RPC `https://testnet-rpc.monad.xyz` is reachable from here. `eth_chainId` returned `0x279f` = **10143** ✓.
- mallbucks used Foundry + viem on 10143 (Ownable2Step, AUSD at `0xa901…22dC`). I'm copying only the pattern, no keys.
- Faucet: faucet.monad.xyz (not verified from here).

## Arc testnet (source: docs.arc.io/arc/references/rpc-endpoints.md, retrieved 2026-12-10)
- RPC `https://rpc.testnet.arc.io`, chain id **5042002**, explorer `explorer.testnet.arc.io`, faucet `faucet.circle.com`.
- Native gas token is **USDC with 18 decimals**. The ERC-20 USDC address is on a separate docs page I haven't read yet.
- `rpc.testnet.arc.network` (my first guess) does not resolve. I added `rpc.testnet.arc.io` to the allowlist, and reachability is not yet confirmed.

## Testnet deployer
- Throwaway key generated in the container at `/tmp/deploy/.deployer_key` (mode 600, never committed).
- **Address `0x713efFBC2F1F82ffdC27Ef1331C0f38E22704C8b`**. It needs faucet gas on both chains. It's testnet-only and never used on mainnet.

## Hosting the app link
- The Cloudflare connector is available in this session (Workers). A single static `index.html` can be deployed as a Worker with static assets. Not yet verified that the account permits it.
- Alternative: GitHub Pages needs the repo public, which is alex's call.

## What fits in ~65 minutes, ranked by vote value
1. Live page with an obvious story: "an AI agent tries to pay, and the mandate says no." It's backed by a Supabase RPC that enforces limits, counterparties by LEI and revocation, plus a hash-chained audit log. **This is the entry.**
2. `MandateVault.sol` deployed on Arc + Monad testnets with the same rules, with tx links shown on the page. **Nice to have.** It depends on faucet funding.
3. Dreambase audit. **Post-submit.**

## Not doing tonight
CCTP, MetaMask delegation, EIP-712 signing, Cedar, solvers, zk credentials. These are in the design doc but out of scope.

## Open questions for alex
- Which Supabase project? (Or create one now: Supabase dashboard → New project.)
- OK to make `disola` public at submit time?
- Hosting: Cloudflare Workers (my pick) or GitHub Pages?
