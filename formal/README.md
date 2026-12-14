# Formal models of selected rules (Lean 4)

A first slice of the regulation corpus in `regulations/`, written as Lean 4
definitions with machine-checked theorems about them, plus a model of
`contracts/MandateVault.sol`. Started 2026-12-11.

**This is not legal advice and not an authoritative statement of any law.**
Every definition is my reading of the text. No lawyer has reviewed any of it.

## Build

```
cd formal
lake build          # needs elan; lean-toolchain pins Lean v4.36.0
python3 ../scripts/check_formal_sources.py
```

Core Lean only, no Mathlib. Builds in a few seconds. CI runs both steps (`lean`
job in `.github/workflows/ci.yml`) and fails on any `sorry`, `axiom` or
`native_decide`. The checked theorems use only Lean's standard axioms
(`propext`, `Quot.sound`) or none.

## What "proved" means here

There are three layers. Only the first two are machine-checked.

1. **Quote → corpus.** Each clause carries a `Source` with a verbatim quote,
   the file and its SHA-256. `scripts/check_formal_sources.py` checks that the
   hash matches the file and `regulations/lock.json` and that the quote occurs
   in the text. 65 anchors, 0 failures as of this commit (5 UK anchors are
   skipped in CI; see below). For Japanese text, where markup splits
   sentences, the quote is also tried with all whitespace removed.
2. **Theorems → definitions.** Lean checks every theorem against the
   definitions. That is real proof, but only *about the model*.
3. **Definition → law. Not checked by anything.** Whether `unauthorized`
   actually means what §1005.2(m) means is my interpretation. This is the weak
   point. Open-textured
   terms ("actual authority", "gross negligence", "adequate measures",
   "reasonable period") are never computed. They come in as
   `Determination` inputs that a person must decide.

## What is covered

Per-item status for all 191 corpus items is in [`COVERAGE.md`](COVERAGE.md):
42 partly formalized, 122 not, 24 not in the corpus (links only or failed),
3 not applicable (licence terms). No item is formalized in full. Every item
that is not formalized has a stated reason there.

| Module | Source | Main results |
|---|---|---|
| `US/RegE` | 12 CFR 1005.2(m), 1005.6(b) | agent given access never makes an "unauthorized" transfer until the bank is told; no fixed cap after the 60-day statement rule |
| `US/RegEErrors` | 12 CFR 1005.11 | an agent overspend is an "error" only if the bank decides it is "incorrect"; no provisional credit, no 45-day extension |
| `US/UCC4A` | 6 Del. C. §§ 4A-103, 108, 201-207, 211, 305, 505 | who bears an unauthorized or misdirected wire: recorded mandate limits, agent-key leaks, relays, cancellation |
| `US/RegERecurring` | 12 CFR 1005.10, 1005.30-35 | recurring authorization needs the consumer's own authentication; variable amounts need 10 days' notice unless a range was chosen; remittance safe harbor needs ≤ 500 in both years; instant delivery empties the 30-minute cancellation right |
| `US/TravelRule` | 31 CFR 1010.410(f), .430(d) | $3,000 inclusive threshold |
| `US/Genius` | GENIUS Act §§2(22), 3(b), 4(a), 4(c)-(d), 20 | effective 2027-01-18 given the corpus; offer ban from 2028-07-18; $10B thresholds partition cleanly; interest ban binds issuers only |
| `US/OFAC` | 31 CFR 501.601-.604 | 10-year records; reject-only enforcement cannot satisfy a blocking obligation |
| `US/SEC17a4` | 17 CFR 240.17a-4(a), (f)(2) | append-only log preserves every prefix |
| `US/CFPB1033` | 12 CFR 1033.421(b), .121(b) | one-year authorization cap; literal compliance tiers overlap |
| `EU/TFR` | Reg 2023/1113 Art 14 | info at any amount; EUR 1,000 "exceeding" |
| `EU/PSD2` | Directive 2015/2366 Arts 64, 71, 73, 74 + *Veracash* | **my first notification model overstated payer rights**; corrected per C-665/23 |
| `EU/SCALowValue` | Delegated Reg 2018/389 Arts 16, 18 | Art 16 ambiguous; TRA ETV monotone, never above EUR 500, any risk flag blocks |
| `EU/MiCA` | Reg 2023/1114 Arts 3, 23, 49, 50, 58(3) | USD EMTs fall under the means-of-exchange cap; gap between trigger and plan target; interest ban reaches CASPs |
| `EU/AMLR` | Reg 2024/1624 Art 19 (from 2027-07-10) | CASPs always identify; doubt about who is acting triggers full CDD |
| `EU/Incidents` | Delegated Reg 2025/301 Art 5; GDPR Art 33 | classifying later can leave more time to file |
| `EU/VerificationOfPayee` | Reg 260/2012 Art 5c (via Reg 2024/886) | once the PSP verified, the payer bears a wrong-payee loss whatever the agent did |
| `EU/CaseLaw` | C-409/22, C-245/18, C-616/11, C-337/20, C-287/19 (+ PSD2 Art 63), C-428/24, C-375/15, C-351/21 | a private mandate is not a payment instrument; formal regularity does not prove consent; late notice has no fallback claim; low-value instruments (≤ EUR 30 / 150) can lose refund rights by contract; a dashboard is not a durable medium |
| `EU/SCAExemptions` | Delegated Reg 2018/389 Arts 10, 10a, 13-15 | every payment exemption is at the PSP's option; only AIS read access within 180 days is a mandatory waiver; variable-amount agent payments are not "recurring" |
| `EU/AIAct` | Reg 2024/1689 Art 113, original and as amended by 2026/1744 | Annex III high-risk obligations moved 487 days to 2027-12-02; not yet applicable today |
| `US/MSB` | 31 CFR 1010.100(ff)(1), (5); 1022.380 | not taking custody does not by itself exclude money transmission (limb (B)); FX dealer strictly over $1,000/day; 180-day registration |
| `UK/Stablecoin` | EMRs regs 39, 45; SI 2026/102 (RAO arts 9AZA, 9M) | 9M "issues" needs offer, own creation and both redemption and reserves from a UK establishment; e-money interest ban binds issuers only |
| `HK/Stablecoin` | Cap. 656 ss. 4, 5, 8, 9, Sch. 2 | a licensed platform may offer an unlicensed offshore USD coin only to Gazette-specified classes; reserve ≥ par at all times, one dip breaks it |
| `CH/Perimeter` | GwV Arts 4(2), 7, 9; BankG Art 1b | value transfer is professional from the first franc; paying interest rules out the fintech licence |
| `JP/EPAgency` | Banking Act Art 2(21), 52-61-2 | an agent relaying payment instructions or reading account data for a depositor, even through a chain of mandates, must register |
| `UK/PSRs` | SI 2017/752 reg 77 | distance-contract limb: payer bears nothing absent fraud; diverges from PSD2 on same facts |
| `TravelRule/Compare` | US, EU, UK, HK, JP, CH | no single threshold works; "send full always" is the only uniform policy; EU obliges, UK permits, others silent on self-hosted |
| `JP/FundsTransfer` | PSA Art 36-2, Order Art 12-2 | type I/II/III caps ¥1,000,000 / ¥50,000 inclusive |
| `Cross/Thresholds` | HK, CH, EU identification; US/UK retention | 10-year retention needed because of OFAC |
| `EU/DORAMajor` | Delegated Reg 2024/1772 Arts 8-9 | malicious unauthorised access to a critical service is major on its own; otherwise two thresholds; one is never enough; boundaries strict |
| `EU/MiCARecords` | Delegated Reg 2025/1140 Arts 2, 4 | append-only corrections keep prior content (same log design as 17a-4); agreement records 5 years, at most 7 |
| `US/OCCStablecoin` | 12 CFR part 15 (OCC final rule, 91 FR 67000, effective 2027-01-18) | interest/yield ban binds issuers only, in the statute's words; no 2-business-day clock for a holder who is not onboarded; self-custody exclusion lost by exclusive key control (the pre-fix vault met it; the fixed vault, with a principal withdraw, does not); $5M de novo floor; reserve withdrawals that pass the (a)(4) guard keep the 1:1 floor; T-bills over 93 days ineligible |
| `EU/MiCACasp` | MiCA Arts 3(1)(17), 54, 70(3), 75(8), 143(3) | controlling the means of access is custody; liability capped at value at loss; no transitional cover left |
| `EU/PSD2Execution` | PSD2 Arts 69(2), 70(1)(e), 72, 83(1), 88 | the payer never bears the burden of proof; a log entry alone proves nothing; wrong IBAN supplied by the agent removes Art 89 liability |
| `JP/EPI` | PSA Art 2(10), 62-3 | buying a stablecoin as agent (代理) for users needs registration even without custody |
| `Contract/MandateVault` | `contracts/MandateVault.sol` | sliding-window period limit proved for every reachable state and matches the SQL rule; principal can recover funds after revoke (both fixed 2026-12-14; the earlier contract failed both) |

## Findings worth acting on

Each depends on the interpretation and assumptions in its module.

1. **Fixed 2026-12-14: MandateVault's period limit was a tumbling window**, not
   "rolling" as its comment said, so an agent could pay twice the limit in two
   seconds across a period boundary, and it disagreed with the Supabase
   sliding window. The contract now uses a sliding window;
   `run_respects_period_limit` proves that from a fresh vault, for any calls
   by anyone, no window of `periodSeconds` holds more than `periodLimit`, and
   the payment log passes the SQL rule. The already-deployed testnet vaults
   still run the old code.
2. **Reg E puts an agent's overspend on the consumer** until the bank is told;
   an on-chain revoke is not that notice. Only if Reg E applies at all.
3. **The EU leans the same way by a different route.** C-409/22 says a mandate
   is not itself a payment instrument and its formal validity does not prove
   consent. A disola mandate the PSP never agreed to sits outside the PSD2
   lost/stolen-instrument regime.
4. **Wrong-payee losses fall on the payer once the PSP verified the payee**
   (IPR Art 5c(8)). The agent is the one reading the mismatch warning, so
   disola's own payee checks are the only protection left.
5. **Sanctions: refusing is not always enough.** If a target has an interest,
   OFAC requires blocking and a report in 10 business days. disola can only
   revert. Program law decides; not in the corpus.
6. **Records: 10 years, not 5**, because of OFAC §501.601.
7. **Travel rule: there is no common threshold.** One-cent transfers need full
   information in the EU, Japan and (unverified) Switzerland, basic in the UK
   and Hong Kong, nothing in the US.
8. **Stablecoin interest: US and EU diverge.** GENIUS binds issuers only; MiCA
   Art 50(2) binds CASPs too.
9. **MiCA's means-of-exchange cap reaches USD stablecoins** in the EU (Art
   58(3)), with a gap between when it triggers and what the remediation plan
   must reach.
10. **DORA's initial-notification clock rewards slower classification**: classify
    at hour 23 and you have one hour; at hour 25, four.
11. **Drafting defects surfaced by formalizing:** SCA Art 16 "and ... or",
    CFPB 1033.121(b)(2)(ii) "both", MiCA Art 23 "higher than" vs "below".
12. **My own error, caught by reading case law:** the first PSD2 model let a
    payer claim any time within 13 months. *Veracash* (C-665/23, 2025) says
    undue delay alone can cost the right. Case law is where the formal models
    are most likely to be wrong. The operative parts of all 41 judgments in
    the corpus were read; 9 are modelled or anchored, and each of the other
    32 has a one-line reason in `COVERAGE.md`. Full reasoning sections were
    not read for most of them.
13. **"We don't hold funds" is not a US MSB defence on its own.** 31 CFR
    1010.100(ff)(5)(i)(B) catches "any other person engaged in the transfer of
    funds"; a non-custodial position has to win on that limb or on a
    limitation, and the guidance that would decide it is not in the corpus.
14. **Japan registers agents by function.** Relaying a depositor's payment
    instruction to a bank, or just reading account data, through any chain of
    mandates, is electronic payment agency business and needs registration.
15. **Hong Kong restricts the distributor, not only the issuer.** Offering a
    non-HKMA-licensed USD stablecoin to the general public is an offence even
    for a licensed platform, unless the offeree is in a Gazette class.
16. **SCA exemptions are the bank's choice.** An agent cannot design around
    SCA with Arts 13-18; the account-servicing PSP decides. The only mandatory
    waiver is AIS read access (Art 10a).
17. **AI Act dates moved.** Regulation 2026/1744 pushed Annex III high-risk
    obligations from 2026-08-02 to 2027-12-02; pre-July-2026 commentary is
    wrong on this.
18. **A mandate bypass is a DORA major incident by itself.** Under 2024/1772
    Art 8(1)(a), successful malicious unauthorised access to systems behind a
    critical service, where it may result in data losses, is major with no
    client, money or duration threshold.
    For an EU financial entity using disola, a compromised agent getting past
    the mandate check starts the 4-hour clock.
19. **US stablecoin redemption rights stop at onboarding.** Under the OCC
    rule the 2-business-day clock starts only once the customer is
    onboarded. An agent holding coins for an un-onboarded principal cannot
    promise that window.
20. **The corpus held 18 empty US rulemakings.** Every Federal Register file
    was a govinfo "Page Not Found" page (HTTP 200) saved as XML. Fixed in
    batch 6: the fetcher now rejects that page and stores GPO's HTML text.
21. **Under Reg E, an agent's overspend may not be an "error" at all.** It is
    not "unauthorized" (1005.2(m)), so the consumer's dispute right under
    1005.11 depends on the bank deciding it was an "incorrect" transfer, which
    the regulation does not define for this case.
22. **Fixed 2026-12-14: MandateVault locked funds forever on revocation.** The
    contract had no withdraw; after `revoke()` no sequence of calls moved
    value out. It now has a principal `withdraw` (any time, any amount):
    `principal_recovers_after_revoke`, and after revocation only the
    principal's withdraw moves value (`after_revoke_only_principal_moves_value`).
    Side effect on the OCC custody "control" test (§15.21(b)(2)(ii)): before,
    only the agent key could move funds, so its holder met the test; now the
    principal can move them without the agent's consent, so on the model's
    reading no single key meets it (`vault_no_single_key_controls`). The
    already-deployed testnet vaults still run the old code.
23. **Stablecoin payments never trigger a CTR; SARs do.** "Currency" is coin
    and paper money; the MSB SAR threshold is $2,000 *aggregated* and
    inclusive, so splitting into small legs does not avoid it.
24. **An agent paying variable recurring bills on a US account** needs the
    consumer's own authenticated authorization and, absent a range option,
    10 days' written notice of each changed amount (1005.10(b), (d)).
25. **One SCA, one payment.** SCA RTS Art 5 binds the authentication code to
    the amount and payees, and Art 4(1) to a single use; an agent cannot
    reuse a principal's authentication for a different amount, payee, or a
    second payment.
26. **EU instant-payment PSPs are forbidden to screen per transaction**
    (IPR Art 5d(2)); they screen customers daily, and "daily" is per
    calendar day, so the gap can approach 48 hours. That is the opposite of
    the US OFAC model.
27. **Holding the agent key can be MiCA custody** (Art 3(1)(17): "controlling
    ... the means of access"), whether or not the operator ever holds the
    assets in its own wallet.
28. **UK: exact-amount pull mandates give up the 8-week refund right**
    (PSRs regs 79-80); open "up to" mandates keep it when a pull surprises.
    And at exactly £800 a crypto transfer triggers CDD while a fiat transfer
    does not (MLRs reg 27(1)(b) vs (7E)).
29. **Japan needs a contract with every bank an agent touches** (Banking Act
    Art 52-61-10), allocating liability for user losses; the EU forbids
    making PIS/AIS depend on such a contract (PSD2 Art 66(5), 67(4)).
30. **A UK small EMI cannot offer payment initiation or account information**
    (EMRs reg 13(4A)), so an agent product built on PIS needs full
    authorisation or a separate registration, whatever its size.
31. **UCC 4A: a mandate the bank has in a record moves the loss; one kept
    inside the agent does not.** Under 4A-202(b) a bank can make an
    unauthorized business wire "effective as the order of the customer" only
    if it also complied with any restriction the customer gave it "evidenced by
    a record". So spending caps and payee lists lodged with the bank shift an
    out-of-mandate loss to the bank; the same limits enforced only by an agent
    or a smart contract the bank never saw do nothing under 4A. Two limits:
    if the order is authorized under agency law (202(a), e.g. apparent
    authority) the customer pays anyway; and 4A does not apply to transfers
    governed by the EFTA (4A-108), i.e. most consumer transfers.
32. **UCC 4A: a leaked agent key is the customer's loss, fault or not.**
    4A-203(a)(2) lets the customer escape only by proving the order was not
    caused by a person entrusted with payment duties or by someone who got
    breach information "from a source controlled by the customer ...
    regardless of ... whether the customer was at fault", and "Information
    includes any access device, computer software". An IP allow-list alone is
    not a security procedure (4A-201, 2022 amendment). A relay between
    customer and bank is the sender's agent, and the terms it transmitted
    bind the sender (4A-206). After the bank accepts an order, revoking the
    mandate does not cancel it without the bank's consent (4A-211(c)).
    A conditional intent ("pay if ...") is not a 4A payment order at all
    (4A-103(a)(1)(i)).


## What is left out, and why

See `COVERAGE.md` for the item-by-item reasons. In short: level 2 acts on forms
and fees have nothing to formalize; proposed US rules are not law; most court
judgments were screened by keyword only; open standards ("reasonably
designed", "appropriate") are named as `Determination`s rather than
formalized; national transpositions of EU directives, Singapore's statute, and
guidance and private rulebooks are not in the corpus.

**UK anchors (11) are checked only where the UK texts have been fetched**
(`python3 scripts/fetch_regulations.py --jur UK`). CI does not fetch them and
reports them as skipped.

## Unverified

- That the SQL migration and `MandateVault.sol` correspond to the Lean models:
  hand translation, not extracted.
- Which SCA Art 16 reading the EBA takes.
- That FinCEN treats stablecoin transfers as "transmittals of funds" under
  1010.410 (FinCEN guidance is link-only in the corpus). The 2020 proposal
  that would have said so in the rule was withdrawn on 2026-11-09
  (`us-fr-2026-22809`), so the rule text still does not.
- Whether the CFPB 1033 compliance dates still stand (the eCFR text is what
  is modelled; the CFPB opened a reconsideration in August 2025,
  `us-fr-2025-16139`, whose outcome is not in the corpus).
- That no GENIUS Act final implementing rule predates 2026-09-20 outside the
  corpus.
- That OFAC's 10-year period replaced a 5-year one.
- FinCEN's CVC guidance (FIN-2019-G001), which is where the US non-custodial
  position actually lives; it is not in the corpus.
- The FCA's stablecoin rules (backing assets, redemption, any interest
  restriction for qualifying stablecoin issuers); not in the corpus.
- HK Gazette notices under Cap. 656 s. 4(2) and s. 9(3); none in the corpus.
- The JP Banking Act ordinance that excludes low-risk acts from electronic
  payment agency business; not in the corpus.
