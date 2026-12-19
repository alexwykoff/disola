# research.md: disola on Tempo

Phase 1 of annotated-dev-workflow. Written 2026-12-14. **Nothing is implemented. No plan yet.** plan.md comes after you review this.

Scope: verify the pasted proposal ("expand to Tempo, not as a port") against primary sources, map it onto the repo as it is today, and list what the plan has to decide. "Retrieved" means the date I read the page. Several pages came from a fetch cache with its own date, noted where shown.

---

## 0. Verdict on the paste, claim by claim

| Paste claim | Verdict | Evidence |
|---|---|---|
| Tempo access keys cap token spend, restrict contracts and recipients, and expire | **True, and more than the paste says.** Limits can be one-time or **periodic**. Scopes cover target, selector and recipient. Revocation is permanent per key ID. | §1 |
| "That covers most of disola's mandate check" | **True for limits/payees/expiry/revoke.** Not covered: legal-entity identity of the payee, assets outside TIP-20, the audit record, sliding windows (Tempo's period is a fixed window). | §1, §4 |
| Each Stripe shared payment token carries usage and expiry limits | **True.** `usage_limits[currency]`, `[max_amount]`, `[expires_at]`, scoped to one seller's `network_business_profile`, revocable. Card rail only. | §2.2 |
| "Accepting these payments through Stripe is in private preview and needs an emailed request" | **Wrong as of today for US businesses.** Stablecoin acceptance is available to businesses in all US states **except New York**. Email is required only for non-US businesses. You still enable "Stablecoins and Crypto" in the Dashboard and Stripe reviews it. | §2.1 |
| "Haven't checked whether the open client alone is enough for step 3" | **The open stack alone is enough.** `mppx` (server and client) accepts and pays Tempo charges to a plain recipient address with no Stripe account. Stripe is only needed if you want the payment to land in a Stripe balance. | §2.1 |
| Make the payee check a KYB check via Stripe Connect | **Works only in a shape you may not want.** Connect KYB status is visible only to the *platform* that onboarded the account. disola would have to be every payee's Connect platform. In a sandbox, test values (`000000000`, `address_full_match`) always pass, so it proves the wiring, not a compliance decision. | §2.3 |
| Stripe Identity sandbox for B2B2C | **Not verified.** I did not read the Identity docs this session. The same caveat as Connect almost certainly applies (test mode returns canned results). | open |
| Google's agent payments protocol also uses "mandate" | **True, and it's central to it.** AP2 v0.2 defines Checkout Mandates and Payment Mandates (SD-JWT, user- or agent-signed, open vs closed). Your earlier validation also lists Mastercard Verifiable Intent. "Mandate" is the industry's word, not yours. | §2.4 |
| Arc is Circle's chain and a rival to Tempo | **Fair framing; opinion, not a sourced fact.** Repo already runs on Arc (5042002) and Monad (10143). | repo |
| Built in 90 minutes on 2026-12-10 | **True per README.** Since then: contract fix, Lean corpus, case file. The deployed vaults still run the pre-fix code. | repo |

Net: the paste's direction is right, two of its risk items are out of date, and its KYB step has a structural problem it doesn't mention.

---

## 1. Tempo: what ships today

**Network status.** Mainnet went live 2026-03-18 alongside MPP ([The Block, 2026-03-18](https://www.theblock.co/news/ecosystems/2026-03-18-tempo-mainnet-goes-live-with-machine-payments-protocol-for-agents-394131)). Mainnet chain ID 4217, fee token USDC ([Alchemy, retrieved 2026-12-14](https://www.alchemy.com/rpc/tempo.md)). Testnet "Moderato", chain ID 42431 ([Alchemy](https://www.alchemy.com/rpc/tempo-moderato.md)), public RPC `rpc.moderato.tempo.xyz`, explorer `explore.testnet.tempo.xyz`, faucet via `tempo_fundAddress` handing out pathUSD/AlphaUSD/etc. ([Tempo faucet docs, cached 2026-12-14](https://tempo.com/developers/docs/quickstart/faucet)). Docs moved from docs.tempo.xyz to tempo.com/developers (302 redirects).

**Upgrade cadence is fast.** T7 through T14 shipped between July and December 2026 ([changelog, cached 2026-12-14](https://tempo.com/developers/docs/changelog)). **T14 hit mainnet on 2026-12-08** and removed admin access keys: only the root key can now authorize or revoke keys. Anything built here can be invalidated by a hardfork within weeks.

**Access keys (Account Keychain precompile)** ([reference, cached 2026-12-14](https://tempo.com/developers/docs/protocol/transactions/AccountKeychain); [TIP-1011](https://tempo.com/developers/docs/protocol/tips/tip-1011)):
- **Expiry**: unix timestamp, must be in the future at authorization.
- **Spending limits**: per TIP-20 token. `period = 0` is a one-time cap; `period > 0` is a recurring cap that **resets to max at `periodEnd`** (fixed window, not sliding).
- **Call scopes**: allowlist of (target, selector, recipients). Unmatched calls revert `CallNotAllowed`. Empty recipient list is not a wildcard.
- **What limits don't cover**: `transferFrom` is only indirectly bounded (approval increases count); non-TIP-20 assets aren't limited; native value transfers don't exist on Tempo.
- **Who controls keys**: root key authorizes and revokes. Limited keys can't change their own limits or scopes. A revoked key ID can never be re-authorized.
- **Spend permissions in Tempo Accounts** wrap this in a hosted approval UI (requires at least one limit and one scope) ([accounts.tempo.xyz, undated](https://accounts.tempo.xyz/docs/guides/spend-permissions)).

**Receive policies (TIP-403 / TIP-1028).** A *payee* can whitelist/blacklist senders and tokens. Blocked inbound transfers don't revert; funds go to `ReceivePolicyGuard` for later claim ([receive policies, cached](https://tempo.com/developers/docs/protocol/tip403/receive-policies)). Activation date not stated on the page. Relevant because it's the payee-side mirror of a mandate.

**What this means for MandateVault.** It can't be ported as-is: it moves native value, and Tempo transactions reject nonzero value. A TIP-20 rewrite would duplicate a protocol feature that's strictly stronger (enforced by the chain, not by your unaudited code). The paste is right to drop it on Tempo.

## 2. Stripe and MPP

### 2.1 MPP and machine payments
- MPP is an HTTP 402 protocol co-authored by Stripe and Tempo; core spec is an IETF individual draft (draft-ryan-httpauth-payment); specs CC0, SDKs MIT/Apache ([tempoxyz/mpp-specs](https://github.com/tempoxyz/mpp-specs), cached 2026-09-16).
- **Availability on Stripe** ([docs.stripe.com/payments/machine, cached 2026-12-13](https://docs.stripe.com/payments/machine)): MPP takes cards via SPTs and stablecoins (MPP: Tempo USDC.e, Solana USDC; x402: Base USDC). Stablecoins: "available to businesses in all US states, except New York"; non-US by email. Machine payments "are available for Connect platforms across all charge types." `hostedFeePayer` can't be used with Connect.
- **Sandbox**: a sandbox key + sandbox deposit address makes `mppx` target Tempo testnet automatically; `npx mppx validate` runs round trips ([MPP guide, cached 2026-12-14](https://docs.stripe.com/payments/machine/mpp)).
- **Without Stripe**: `mppx/server` `tempo({ recipient })` and `mppx/client` `tempo({ account })` work against any address ([mppx README, cached 2026-11-18](https://raw.githubusercontent.com/wevm/mppx/main/README.md)). **Unverified:** whether the `mppx` client accepts a Tempo *access-key* account rather than a root private key. It takes a viem account and viem has access-key accounts ([viem access keys](https://viem.sh/tempo/guides/access-keys)), so it probably works, but I haven't run it. **This is the single most important thing to prove first**, because the whole design is "the agent pays with a scoped key".
- **MPP sessions**: escrowed deposit on Tempo, per-unit vouchers, periodic settlement ([sessions guide, cached 2026-12-13](https://docs.stripe.com/payments/machine/mpp/sessions)). A session deposit is itself a spending cap per payee.

### 2.2 Shared payment tokens (cards)
Issued by the agent to one seller profile, with `usage_limits` (currency, max_amount, expires_at), revocable, under "agentic commerce agent services preview" terms ([SPT docs, agent view, cached 2026-12-14](https://docs.stripe.com/agentic-commerce/concepts/shared-payment-tokens.md?agent-seller=agent)).

### 2.3 Stripe's own agent spend controls (the "derivative" risk)
- **Issuing for agents**: per-agent virtual cards, spending limits per authorization or daily/weekly/monthly/yearly/all-time, MCC allow/deny lists, **real-time authorization webhook** to approve/decline every attempt with your own logic, freeze, disputes. Apply via Dashboard ([docs, cached 2026-12-14](https://docs.stripe.com/issuing/agents)). This is a mandate engine with a bank behind it, on the card rail.
- **Link for agents**: every spend request needs the person's approval; spending limits are "planned" ([Stripe blog, 2026-04-29](https://stripe.com/blog/giving-agents-the-ability-to-pay)).
- **Privy** (Stripe acquired it, [The Block, 2025-06-11](https://www.theblock.co/news/deals/2025-06-11-payment-giant-stripe-to-buy-crypto-wallet-firm-privy-report-357803)): policy engine with transfer limits, recipient/contract allowlists, calldata constraints, and a `tempo_transaction` field source ([Privy policies](https://docs.privy.io/controls/policies/overview.md)). Stateful time-window limits only for Ethereum methods per that page.
- **Stripe profiles**: public business identity (`@handle`, `profile_…`), used as `networkId` in MPP and as the SPT seller scope. The docs say businesses can "find, verify, and connect" but **document no KYB-verified indicator** other than a nonprofit badge ([profiles docs, cached 2026-12-12](https://docs.stripe.com/get-started/account/profile)).
- **Connect KYB in sandbox**: test EIN `000000000`, address `address_full_match`, DOB `1901-01-01` pass; other values trigger failure or OFAC paths ([testing verification v2, cached 2026-11-25](https://docs.stripe.com/connect/testing-verification.md?accounts-namespace=v2)). The status is readable only by the platform.

So Stripe already ships, across three products, limits + payee scoping + revoke + real-time decisioning. **Anything a Stripe reviewer sees as "spend limits for agents" will read as derivative.**

### 2.4 "Mandate" naming
AP2 v0.2 (Google, Apache 2.0): Checkout Mandate and Payment Mandate, SD-JWT, signed by user or by agent under a user-signed open mandate; constraints are an extension point; recommends short `exp` ([AP2 spec, cached 2026-12-14](https://ap2-protocol.org/ap2/specification/)). disola's mandate today is an **unsigned database row** (gaps-disola.md). In an interview, "how is yours different from AP2's" has an uncomfortable honest answer today: AP2's is signed and yours isn't. The difference you can defend is the *institutional* side: who issued it (a legal entity), to whom (a KYB'd payee), the refusal record, and the legal effect of where it's held (§3).

## 3. The UCC 4A finding and access keys

From `formal/Disola/US/UCC4A.lean` (Delaware text, **not reviewed by a lawyer**):
- `outside_recorded_mandate_not_effective`: a restriction the customer gave the **bank in a record** moves the loss for an out-of-mandate unauthorized order to the bank.
- `unrecorded_mandate_ignored`: the same limits kept only in the agent or a contract the bank never saw do nothing under 202(b).
- `agent_key_leak_is_customer_loss`: a leaked agent key is a "customer-controlled source", so the customer can't escape under 203(a)(2).

What this means for "use Tempo access keys for limits":
1. **4A probably doesn't apply to a self-custodied Tempo transfer at all.** 4A allocates loss between a customer and a *receiving bank* that accepted a payment order. A root key signing a TIP-20 transfer has no bank in the loop, so there's nobody to shift loss to, with or without a record. Whether 4A reaches any stablecoin transfer is a legal question the Lean file explicitly doesn't decide.
2. **So under 4A, access keys and MandateVault are equivalent: neither moves loss.** What access keys do is *bound* the loss mechanically: a leaked agent key can lose at most the key's limit per period, enforced by the chain. That's the honest value, and it's physics, not law.
3. **Where 4A could matter is custodial**: if the principal's funds sit with a regulated custodian or bank that executes on the agent's instruction, then a mandate the principal lodged *with that institution, in a record* is the thing that moves loss. That's a different product shape: disola produces the signed mandate record and delivers it to the custodian, rather than enforcing anything itself.
4. That point **strengthens a version of the pitch you haven't built** (mandate-as-legal-record) and is **neutral to weakly negative** for the version in the paste (access keys are the right enforcement, but they don't carry legal weight). Don't present it as legal advice; present it as "here's a question I formalized and here's what it implies, unreviewed."

## 4. What disola adds on top of Tempo + Stripe (as far as I can find)

| Piece | Tempo | Stripe | disola today |
|---|---|---|---|
| Per-tx / periodic limits | Yes (fixed window) | Issuing: yes | Yes (sliding window, DB + old contract) |
| Payee allowlist by address | Yes (scopes/recipients) | SPT: one seller; Issuing: MCC | Yes (by LEI → address) |
| Payee as a legal entity | No | Profile handle; KYB only for own platform | LEI, format-checked only, not looked up |
| Refusals recorded | Reverts on chain (only if submitted) | Issuing: `authorization.created` incl. declines | Hash-chained log of accepts and refusals |
| Investigator case file | No | No | Yes (`agent_case`, web/audit) |
| One mandate compiled to several enforcement points | No | No | **No** (DB and contract configured separately; known drift) |
| Signed mandate | Key authorization is signed by root | SPT created via API | **No** |

The column that matters: the only pieces nobody else documents are the **refusal-inclusive, tamper-evident case file** and **payee identity as a legal entity**. The best new piece Tempo enables is **"compile one mandate into a Tempo key authorization"**, which also closes disola's own DB/contract drift gap with a protocol feature instead of more Solidity.

Caveat already in your validation doc: "unclaimed in documentation, not shown to be absent from products." Issuing's authorization webhook and `issuing_authorization.created` (which fires on declines) is close to a refusal log on the card rail.

## 5. The audience

The posting the paste refers to is titled "Staff Product Manager, Experimental Bets" in Stripe's job search and "Experimental Projects" on mirrors. Description (via [Mind the Product listing, posted 2026-12-01](https://www.mindtheproduct.com/jobs/listing/staff-product-manager-experimental-bets-46a5147ee896657f/)): an "in-house innovation lab" that goes "from concept to functional prototype in just days", PM must "kill projects when necessary", wants side projects/open source and "leveraging the latest advancement in AI to move faster". No mention of stablecoins, agents or crypto.

Implication: what reads well to that team is **speed plus judgment**: a working thing, a crisp statement of what's already solved by Stripe/Tempo, a falsifiable claim about what isn't, and explicit kill criteria. Breadth (four steps, B2B2C, Identity) reads worse than one sharp demo plus a memo. This is my inference from the posting, not something they've said.

## 6. Prior attempts that failed or retreated (from your validation doc, 2026-12-11, not re-verified today)
- **Coinbase Agentic Wallet + Payments MCP**: being retired, funds inaccessible after 2027-01-15, replaced by approve-every-action.
- **OpenAI Instant Checkout**: ended after ~6 months (low merchant onboarding, low conversion).
- **Safe Safenet**: shrank from "onchain VisaNet" to a beta of overridable checks; guarantees deferred.
- **SET (1996–97)**: cryptographic proof of consent without a liability shift went nowhere; 3-DS spread once liability moved.
Pattern relevant here: autonomous agent spend keeps getting pulled back to per-action human approval, and proof-of-authorization only gets adopted when a rule attaches liability to it. That's exactly the §3 point.

## 7. Repo facts the plan must respect
- `contracts/MandateVault.sol`: native-value vault; fixed on main (withdraw any time, sliding window). **Deployed Arc/Monad vaults still run pre-fix code** (`deployments.json`); redeploy needs your throwaway key.
- Supabase: `submit_intent` / `revoke_mandate` / `agent_view` / `reset_demo` / `agent_case`, RLS with no policies, hash-chained `audit_log` with per-org advisory lock. Chains are a text array on `mandates` (`allowed_chains`), assets likewise. Adding `tempo-moderato` is a data change plus whatever the page renders.
- `web/` is static, supabase-js from jsDelivr, deployed by Vercel on push. No server code today. **An MPP server and an agent client both need a server runtime** (Vercel functions or Supabase edge functions); none exists yet.
- Tests: hardhat contract tests, SQL scenario in CI against Postgres 17, web coverage script.
- **Network from this container**: `rpc.moderato.tempo.xyz` and `rpc.tempo.xyz` are **blocked** by the session allowlist (verified: proxy 403). `api.stripe.com` and `api.gleif.org` are not on the allowlist either. Implementation from here needs those hosts added, or runs on your machine.

## 8. Unknown unknowns and questions the plan will hinge on

1. **Does the mppx client pay with an access key?** If not, the "agent holds a scoped key" story needs custom client code. Prove this in 30 minutes before anything else.
2. **Fixed vs sliding window.** Tempo resets at `periodEnd`, so an agent can spend 2× the limit across a boundary. disola's DB uses a sliding window. If you compile one mandate to both, they'll disagree. Pick one semantics and say so on the page.
3. **Who is the payee in a real MPP flow?** For a Stripe-backed endpoint the on-chain recipient is a **Stripe deposit address**, not the business. An access-key recipient allowlist then allowlists Stripe's address, and the business identity lives only in the 402 challenge (`networkId` = Stripe profile). Payee identity has to be checked **off-chain at the challenge**, which is exactly disola's layer. This is a real, specific gap and a good demo beat.
4. **KYB shape.** Options: (a) Connect sandbox, disola as platform (proves wiring, makes disola a marketplace); (b) Stripe profile ID from the 402 challenge (real, not a KYB attestation); (c) GLEIF LEI lookup (real public registry, issuer-validated, free API at api.gleif.org; not checked this session for current terms). (b)+(c) is real data; (a) is theatre in a sandbox.
5. **Signing.** AP2 comparison will come up. A mandate signed by the principal's root key, whose hash is bound into the Tempo key authorization, would answer "is yours signed" with yes, cheaply. Not verified whether a key authorization can carry an arbitrary hash; if not, the audit log carries it.
6. **Testnet tokens are not USDC.e.** Moderato faucet gives pathUSD/AlphaUSD. A Stripe sandbox round trip uses whatever mppx's testnet config uses; not verified which token.
7. **T14 removed admin keys a week ago.** Docs, SDKs and examples may lag. Budget for SDK churn.
8. **Arc/Monad.** Keep, drop, or freeze? Dropping looks like chasing the audience; keeping with stale buggy vaults looks careless. Cheapest honest option: mark them "pre-fix, superseded" on the page unless you redeploy.
9. **Authorship.** The paste is right that a 90-minute build plus a large Claude-written corpus invites "which decisions were yours." The plan should leave a decision log in your words, not mine.
10. **Kill criterion.** The team explicitly values killing projects. A one-line kill criterion on the page ("if Stripe ships payee identity checks in MPP challenges, this layer is a feature, stop") would signal the judgment they're hiring for.

## Sources
Tempo: [Account Keychain](https://tempo.com/developers/docs/protocol/transactions/AccountKeychain) · [TIP-1011](https://tempo.com/developers/docs/protocol/tips/tip-1011) · [changelog](https://tempo.com/developers/docs/changelog) · [receive policies](https://tempo.com/developers/docs/protocol/tip403/receive-policies) · [faucet](https://tempo.com/developers/docs/quickstart/faucet) · [spend permissions](https://accounts.tempo.xyz/docs/guides/spend-permissions) · [Alchemy mainnet](https://www.alchemy.com/rpc/tempo.md) · [Alchemy Moderato](https://www.alchemy.com/rpc/tempo-moderato.md) · [The Block mainnet launch](https://www.theblock.co/news/ecosystems/2026-03-18-tempo-mainnet-goes-live-with-machine-payments-protocol-for-agents-394131) · [viem access keys](https://viem.sh/tempo/guides/access-keys)
MPP: [mpp-specs](https://github.com/tempoxyz/mpp-specs) · [mppx README](https://raw.githubusercontent.com/wevm/mppx/main/README.md)
Stripe: [machine payments](https://docs.stripe.com/payments/machine) · [MPP guide](https://docs.stripe.com/payments/machine/mpp) · [MPP sessions](https://docs.stripe.com/payments/machine/mpp/sessions) · [SPTs](https://docs.stripe.com/agentic-commerce/concepts/shared-payment-tokens.md?agent-seller=agent) · [Issuing for agents](https://docs.stripe.com/issuing/agents) · [Giving agents the ability to pay](https://stripe.com/blog/giving-agents-the-ability-to-pay) · [Stripe profiles](https://docs.stripe.com/get-started/account/profile) · [Connect testing verification](https://docs.stripe.com/connect/testing-verification.md?accounts-namespace=v2) · [Privy acquisition](https://www.theblock.co/news/deals/2025-06-11-payment-giant-stripe-to-buy-crypto-wallet-firm-privy-report-357803) · [Privy policies](https://docs.privy.io/controls/policies/overview.md)
Other: [AP2 spec](https://ap2-protocol.org/ap2/specification/) · [GLEIF API](https://www.gleif.org/en/lei-data/gleif-api) · [Experimental Bets posting](https://www.mindtheproduct.com/jobs/listing/staff-product-manager-experimental-bets-46a5147ee896657f/)
