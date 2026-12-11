# Regulatory corpus

Primary legal texts for the seven jurisdictions in the coordinator's ranking (US, UK, EU, Singapore, Hong Kong, Japan, Switzerland), plus two international codes, gathered as raw material for formalising mandate rules. Retrieved 2026-12-11.

**This is a reading corpus, not legal advice and not a determination of which rules apply to disola.** Deciding applicability is the legal work no database does.

## Scope (my assumption, not specified by alex)
Only the areas that bear on disola as discussed so far:
- stablecoin and e-money token rules
- payments law: authorisation, unauthorised-transaction liability, authentication
- AML, travel rule, sanctions
- recordkeeping and audit logs
- FX conduct
- supervision and automated pre-trade controls, AI rules
- vendor and operational-resilience rules

Out of scope: securities and derivatives law generally, tax, consumer credit, data localisation, insurance law. Say if the scope should change.

## Layout
| Path | What |
|---|---|
| `manifest.json` | Every item: id, jurisdiction, title, citation, topics, official URL, how to fetch it, licence key, notes. Includes items kept as links only. |
| `lock.json` | Generated. For each item, either `fetched` (retrieval time, version or in-force date, source URL, sha256, bytes per file), `index-only` (with the reason) or `failed` (with the error). |
| `us/ uk/ eu/ sg/ hk/ jp/ ch/ intl/` | The texts, in the official machine-readable format where one exists. |
| `../scripts/fetch_regulations.py` | Re-fetches everything (`python3 scripts/fetch_regulations.py`, or `--only id1,id2`, `--jur EU,CH`). Uses curl only, no dependencies. |

## Formats and sources
| Jurisdiction | Source used | Format | Version semantics |
|---|---|---|---|
| US regulations | eCFR versioner API (`www.ecfr.gov`) | eCFR XML | Point-in-time, as of the date in `lock.json` |
| US statutes | GPO govinfo (`www.govinfo.gov`) | USLM XML + PDF | Enrolled public law as passed |
| US rulemakings | Federal Register API for metadata; GPO govinfo for text | FR XML | As published. `federalregister.gov` puts document text behind a bot check, so text comes from govinfo, its official publisher |
| UK | legislation.gov.uk | CLML XML | Latest revised version. Most items carry **unapplied effects**: amendments the editors have not yet worked in. Check the "Changes to legislation" notes before relying on any section |
| EU | Publications Office Cellar REST API and SPARQL (`publications.europa.eu`) | XHTML | Original Official Journal text (authentic), plus `*.consolidated.xhtml`, the latest consolidated version Cellar lists on or before the retrieval date (not authentic). Where the newest consolidation is just the base act, no English file is served and the original is current. EUR-Lex itself serves an AWS WAF bot challenge, so it was not used |
| Hong Kong | Department of Justice bulk XML on DATA.GOV.HK (`resource.data.one.gov.hk`) | HKLM XML, English and Traditional Chinese | Current version, dated in `lock.json`. Both languages are equally authentic |
| Japan | e-Gov Law API v2 (`laws.e-gov.go.jp`) | Japanese Standard Law XML | Current enforced revision. Japanese only |
| Switzerland | Fedlex linked data (`fedlex.data.admin.ch`) | Akoma Ntoso XML in DE, FR and EN where available | Latest consolidation in force. DE/FR/IT are official, EN is not |

## Licence policy
The repo is **public**, so only texts whose reuse terms were checked are committed. Everything else is a link in `manifest.json`.

| Key | Basis (checked 2026-12-11 unless noted) |
|---|---|
| `us-public-domain` | 17 U.S.C. 105 |
| `uk-ogl-3` | Open Government Licence v3.0, stated in the legislation.gov.uk footer |
| `eu-2011-833` | Commission Decision 2011/833/EU, committed as `eu/eu-reuse-decision.xhtml` |
| `hk-datagovhk` | DATA.GOV.HK Terms v1.2 (2025-05-26): commercial reuse allowed, attribution to the HKSAR Government, DoJ and DATA.GOV.HK required |
| `jp-copyright-art13` | Copyright Act Art. 13: statutes and government translations of them carry no copyright. Committed as `jp/jp-345AC0000000048.xml` |
| `ch-copa-art5` | Swiss Copyright Act Art. 5: enactments carry no copyright. Committed as `ch/ch-copa.*.xml` |
| `gfxc-terms` | GFXC terms of use: reproduce unmodified, with acknowledgement, no implied endorsement |
| `sg-sso-terms` | SSO terms cl. 13: reuse allowed with a copyright notice; automated extraction only 05:00 to 07:00 Singapore time; permission revocable |
| `hkma-noncommercial` | HKMA terms: reproduction for non-commercial purposes only. disola is commercial, so link only |
| `finma-consent` | FINMA terms: any reproduction needs prior written consent. Link only. FINMA *ordinances* are on Fedlex and are enactments, so they are committed |
| `copyrighted` | FINRA rules, UCC model text (ALI/ULC), PSR directions. Link only |
| `unverified` | Terms not checked. Link only |

Attribution: Hong Kong texts © HKSAR Government, from DATA.GOV.HK. UK texts contain public sector information licensed under the Open Government Licence v3.0. EU texts © European Union, https://eur-lex.europa.eu.

## What is not here, and why
- **UK texts (6 items) are fetch-on-demand by decision.** GitHub push protection flags them as Mailgun API keys. They aren't: legislation.gov.uk names each amendment record `key-` plus 32 hex characters (2,554 such ids across the six files), which matches Mailgun's pattern. Run `python3 scripts/fetch_regulations.py --jur UK` to get them locally; `regulations/uk/*.xml` is gitignored. `lock.json` holds the sha256 of the copies retrieved on 2026-12-11.
- **Singapore Payment Services Act 2019.** Singapore Statutes Online returned HTTP 403 at 03:17 SGT, outside the 05:00 to 07:00 SGT window its terms allow for automated extraction. The fetcher refuses to run outside that window. Retry inside it.
- **MAS notices and guidelines (PSN02, stablecoin framework, E-Payments User Protection Guidelines, TRM).** `www.mas.gov.sg` served a maintenance page at 19:20 and again at 20:10 UTC on 2026-12-11, and MAS's reuse terms were not checked.
- **FATF Recommendations.** The PDF returned HTTP 403, and reuse terms were not checked.
- **FINRA rules, FCA Handbook, PSR Specific Direction 20, UCC Article 4A, FINMA Guidance 06/2024, HKMA stablecoin guideline.** Copyrighted, non-commercial only, or terms unverified. Linked only.
- **EU consolidated texts and national transpositions.** PSD2, EMD2 and MiFID II are directives: what binds a firm is each member state's transposing law, which is not collected. Consolidated EU texts are added where Cellar has one, so check the date in the table. PSD3 and the new Payment Services Regulation: a Cellar SPARQL search on 2026-12-11 found no 2025 or 2026 regulation or directive with "payment services" in its English title, which suggests neither has been published in the Official Journal yet. A title search can miss things, so treat this as likely, not certain.
- **US state money transmission law (about 50 regimes) and NY BitLicense.** Needs a first customer's states to scope.
- **English translations for Japan.** japaneselawtranslation.go.jp returned HTTP 403 to automated requests on 2026-12-11, so none were fetched. Its translations are unofficial and lag amendments. Government translations carry no copyright (Copyright Act Art. 13(iv)), so they could be committed if fetched another way.
- **Swiss English gaps.** The latest consolidations of the Anti-Money Laundering Ordinance and the Banking Act (2026-10-01) have no English version, only DE and FR. The Financial Market Infrastructure Act's latest consolidation on Fedlex is dated 2024-02-01 and the Embargo Act's 2022-01-01.
- **Sanctions lists, guidance, enforcement actions, case law and private rulebooks** (card schemes, Faster Payments reimbursement rules, bank account terms). Per earlier findings these often bite harder than statute. None of it is here.

## Status of every item
Generated by `scripts/render_regulations_readme.py`. UK files are fetched on demand and not in the repo (see above).

| Jur. | Item | Citation | Status | Version | Licence |
|---|---|---|---|---|---|
| US | [Regulation E (Electronic Fund Transfers)](https://www.ecfr.gov/current/title-12/part-1005) | 12 CFR Part 1005 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [Bank Secrecy Act regulations: general provisions (incl. funds-transfer travel rule)](https://www.ecfr.gov/current/title-31/part-1010) | 31 CFR Part 1010 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [Bank Secrecy Act regulations: money services businesses](https://www.ecfr.gov/current/title-31/part-1022) | 31 CFR Part 1022 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [OFAC Reporting, Procedures and Penalties Regulations](https://www.ecfr.gov/current/title-31/part-501) | 31 CFR Part 501 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [SEC Rule 17a-4: records to be preserved by broker-dealers](https://www.ecfr.gov/current/title-17/section-240.17a-4) | 17 CFR 240.17a-4 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [SEC Rule 15c3-5: risk management controls for brokers with market access](https://www.ecfr.gov/current/title-17/section-240.15c3-5) | 17 CFR 240.15c3-5 | fetched | eCFR as of 2026-12-09 | us-public-domain |
| US | [GENIUS Act (Guiding and Establishing National Innovation for U.S. Stablecoins Act)](https://www.govinfo.gov/app/details/PLAW-119publ27) | Pub. L. 119-27 | fetched | enrolled public law | us-public-domain |
| US | [Electronic Fund Transfer Act](https://uscode.house.gov/view.xhtml?req=granuleid:USC-prelim-title15-chapter41-subchapter6&edition=prelim) | 15 U.S.C. 1693 et seq. | link only |  | us-public-domain |
| US | [OCC final rule implementing the GENIUS Act for issuance of stablecoins](https://www.federalregister.gov/d/2026-21706) | Federal Register doc. 2026-21706 | fetched | Rule, published 2026-10-23, 91 FR 67000 | us-public-domain |
| US | [Treasury final rule: Stablecoin Certification Review Committee procedures for state certifications](https://www.federalregister.gov/d/2026-19966) | Federal Register doc. 2026-19966 | fetched | Rule, published 2026-09-30, 91 FR 61688 | us-public-domain |
| US | [Federal Reserve proposed rule implementing its GENIUS Act responsibilities](https://www.federalregister.gov/d/2026-19860) | Federal Register doc. 2026-19860 | fetched | Proposed Rule, published 2026-09-29, 91 FR 61580 | us-public-domain |
| US | [Treasury proposed rule: payment stablecoin issuance, offer and sale](https://www.federalregister.gov/d/2026-16796) | Federal Register doc. 2026-16796 | fetched | Proposed Rule, published 2026-08-18, 91 FR 53368 | us-public-domain |
| US | [OCC proposed rule: permitted payment stablecoin issuer AML/CFT and sanctions](https://www.federalregister.gov/d/2026-12692) | Federal Register doc. 2026-12692 | fetched | Proposed Rule, published 2026-06-24, 91 FR 37840 | us-public-domain |
| US | [FinCEN proposed rule: permitted payment stablecoin issuer customer identification program](https://www.federalregister.gov/d/2026-12460) | Federal Register doc. 2026-12460 | fetched | Proposed Rule, published 2026-06-22, 91 FR 37234 | us-public-domain |
| US | [FDIC proposed rule: BSA and sanctions standards for FDIC-supervised stablecoin issuers](https://www.federalregister.gov/d/2026-11342) | Federal Register doc. 2026-11342 | fetched | Proposed Rule, published 2026-06-05, 91 FR 34171 | us-public-domain |
| US | [NCUA proposed rule implementing the GENIUS Act](https://www.federalregister.gov/d/2026-09915) | Federal Register doc. 2026-09915 | fetched | Proposed Rule, published 2026-05-18, 91 FR 28956 | us-public-domain |
| US | [FDIC proposed rule: GENIUS Act requirements for FDIC-supervised issuers](https://www.federalregister.gov/d/2026-06974) | Federal Register doc. 2026-06974 | fetched | Proposed Rule, published 2026-04-10, 91 FR 18534 | us-public-domain |
| US | [FinCEN/OFAC proposed rule: permitted payment stablecoin issuer AML/CFT program and sanctions compliance](https://www.federalregister.gov/d/2026-06963) | Federal Register doc. 2026-06963 | fetched | Proposed Rule, published 2026-04-10, 91 FR 18582 | us-public-domain |
| US | [Treasury proposed rule: principles for 'substantially similar' state stablecoin regimes](https://www.federalregister.gov/d/2026-06489) | Federal Register doc. 2026-06489 | fetched | Proposed Rule, published 2026-04-03, 91 FR 16844 | us-public-domain |
| US | [FinCEN: withdrawal of the proposed rule on the funds-transfer travel-rule threshold and CVC clarification](https://www.federalregister.gov/d/2026-22809) | Federal Register doc. 2026-22809 | fetched | Proposed Rule, published 2026-11-09, 91 FR 70824 | us-public-domain |
| US | [Uniform Commercial Code Article 4A (Funds Transfers)](https://www.uniformlaws.org/acts/ucc) | UCC 4A, as enacted by each state | link only |  | copyrighted |
| US | [FINRA Rule 3110 (Supervision)](https://www.finra.org/rules-guidance/rulebooks/finra-rules/3110) | FINRA Rule 3110 | link only |  | copyrighted |
| US | [FINRA Rule 4360 (Fidelity Bonds)](https://www.finra.org/rules-guidance/rulebooks/finra-rules/4360) | FINRA Rule 4360 | link only |  | copyrighted |
| US | [State money transmission laws (about 50 regimes) and NY BitLicense](https://www.csbs.org/csbs-money-transmission-modernization-act-mtma) | e.g. 23 NYCRR Part 200; CSBS Money Transmission Modernization Act | link only |  | unverified |
| UK | [Payment Services Regulations 2017](https://www.legislation.gov.uk/uksi/2017/752) | SI 2017/752 | fetch on demand | valid 2026-04-28; unapplied effects outstanding | uk-ogl-3 |
| UK | [Electronic Money Regulations 2011](https://www.legislation.gov.uk/uksi/2011/99) | SI 2011/99 | fetch on demand | valid 2026-02-25; unapplied effects outstanding | uk-ogl-3 |
| UK | [Money Laundering, Terrorist Financing and Transfer of Funds Regulations 2017](https://www.legislation.gov.uk/uksi/2017/692) | SI 2017/692 | fetch on demand | valid 2026-06-30; unapplied effects outstanding | uk-ogl-3 |
| UK | [Financial Services and Markets Act 2000 (Cryptoassets) Regulations 2026](https://www.legislation.gov.uk/uksi/2026/102) | SI 2026/102 | fetch on demand | valid 2026-11-19 | uk-ogl-3 |
| UK | [Financial Services and Markets Act 2023](https://www.legislation.gov.uk/ukpga/2023/29) | 2023 c. 29 | fetch on demand | valid 2026-11-19; unapplied effects outstanding | uk-ogl-3 |
| UK | [Sanctions and Anti-Money Laundering Act 2018](https://www.legislation.gov.uk/ukpga/2018/13) | 2018 c. 13 | fetch on demand | valid 2026-10-15; unapplied effects outstanding | uk-ogl-3 |
| UK | [PSR Specific Direction 20: APP scam reimbursement requirement (amended July 2024)](https://www.psr.org.uk/media/rqrpnb0w/amended-specific-direction-20-july-2024.pdf) | PSR SD20 | link only |  | copyrighted |
| UK | [FCA Handbook (incl. SCA-RTS, PS rules, cryptoasset and stablecoin rules)](https://www.handbook.fca.org.uk/) | FCA Handbook | link only |  | unverified |
| EU | [Markets in Crypto-Assets Regulation (MiCA)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32023R1114) | Regulation (EU) 2023/1114 (CELEX 32023R1114) | fetched | original OJ + consolidated to 2024-01-09 | eu-2011-833 |
| EU | [Transfer of Funds Regulation (recast; crypto travel rule)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32023R1113) | Regulation (EU) 2023/1113 (CELEX 32023R1113) | fetched | original OJ; latest consolidation listed 2023-06-09 (base version, no English file served) | eu-2011-833 |
| EU | [Payment Services Directive 2 (PSD2)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32015L2366) | Directive (EU) 2015/2366 (CELEX 32015L2366) | fetched | original OJ + consolidated to 2025-01-17 | eu-2011-833 |
| EU | [RTS on strong customer authentication and secure communication](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32018R0389) | Delegated Regulation (EU) 2018/389 (CELEX 32018R0389) | fetched | original OJ + consolidated to 2023-09-12 | eu-2011-833 |
| EU | [Electronic Money Directive 2](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32009L0110) | Directive 2009/110/EC (CELEX 32009L0110) | fetched | original OJ; latest consolidation listed 2009-10-10 (base version, no English file served) | eu-2011-833 |
| EU | [Instant Payments Regulation (incl. verification of payee)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32024R0886) | Regulation (EU) 2024/886 (CELEX 32024R0886) | fetched | original OJ only (no consolidation listed) | eu-2011-833 |
| EU | [Digital Operational Resilience Act (DORA)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32022R2554) | Regulation (EU) 2022/2554 (CELEX 32022R2554) | fetched | original OJ; latest consolidation listed 2022-12-27 (base version, no English file served) | eu-2011-833 |
| EU | [Artificial Intelligence Act](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32024R1689) | Regulation (EU) 2024/1689 (CELEX 32024R1689) | fetched | original OJ + consolidated to 2026-07-27 | eu-2011-833 |
| EU | [Anti-Money Laundering Regulation (AMLR)](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32024R1624) | Regulation (EU) 2024/1624 (CELEX 32024R1624) | fetched | original OJ; latest consolidation listed 2024-06-19 (base version, no English file served) | eu-2011-833 |
| EU | [MiFID II](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32014L0065) | Directive 2014/65/EU (CELEX 32014L0065) | fetched | original OJ + consolidated to 2026-06-06 | eu-2011-833 |
| EU | [RTS 6: organisational requirements for algorithmic trading](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32017R0589) | Delegated Regulation (EU) 2017/589 (CELEX 32017R0589) | fetched | original OJ; latest consolidation listed 2017-03-31 (base version, no English file served) | eu-2011-833 |
| EU | [General Data Protection Regulation](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32016R0679) | Regulation (EU) 2016/679 (CELEX 32016R0679) | fetched | original OJ + consolidated to 2016-05-04 | eu-2011-833 |
| EU | [Commission Decision on the reuse of Commission documents](https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX:32011D0833) | Decision 2011/833/EU (CELEX 32011D0833) | fetched | original OJ only (no consolidation listed) | eu-2011-833 |
| EU | [EU restrictive measures (e.g. Russia: Regs 833/2014 and 269/2014)](https://www.sanctionsmap.eu/) | various | link only |  | eu-2011-833 |
| SG | [Payment Services Act 2019](https://sso.agc.gov.sg/Act/PSA2019) | Act 2 of 2019 | **not retrieved** |  | sg-sso-terms |
| SG | [MAS Notice PSN02: AML/CFT for digital payment token services](https://www.mas.gov.sg/regulation/notices/psn02-aml-cft-notice---digital-payment-token-service) | MAS Notice PSN02 | link only |  | unverified |
| SG | [MAS stablecoin regulatory framework (single-currency stablecoins)](https://www.mas.gov.sg/) | MAS response to consultation, Aug 2023 | link only |  | unverified |
| SG | [MAS E-Payments User Protection Guidelines](https://www.mas.gov.sg/regulation/guidelines/e-payments-user-protection-guidelines) | MAS EUPG | link only |  | unverified |
| SG | [MAS Technology Risk Management Guidelines](https://www.mas.gov.sg/regulation/guidelines/technology-risk-management-guidelines) | MAS TRM Guidelines (Jan 2021) | link only |  | unverified |
| HK | [Stablecoins Ordinance](https://www.elegislation.gov.hk/hk/cap656) | Cap. 656 | fetched | version 2026-09-10 (EN, zh-Hant) | hk-datagovhk |
| HK | [Anti-Money Laundering and Counter-Terrorist Financing Ordinance](https://www.elegislation.gov.hk/hk/cap615) | Cap. 615 | fetched | version 2026-09-24 (EN, zh-Hant) | hk-datagovhk |
| HK | [Payment Systems and Stored Value Facilities Ordinance](https://www.elegislation.gov.hk/hk/cap584) | Cap. 584 | fetched | version 2025-05-23 (EN, zh-Hant) | hk-datagovhk |
| HK | [HKMA Guideline on Supervision of Licensed Stablecoin Issuers (July 2025)](https://www.hkma.gov.hk/media/eng/doc/key-functions/ifc/stablecoin-issuers/Guideline_on_supervision_of_licensed_stablecoin_issuers_eng.pdf) | HKMA, 2025-07-29 | link only |  | hkma-noncommercial |
| JP | [Payment Services Act (資金決済に関する法律)](https://laws.e-gov.go.jp/law/421AC0000000059) | Act No. 59 of 2009 | fetched | in force version 2026-08-12 | jp-copyright-art13 |
| JP | [Payment Services Act Enforcement Order (資金決済に関する法律施行令)](https://laws.e-gov.go.jp/law/422CO0000000019) | Cabinet Order No. 19 of 2010 | fetched | in force version 2026-06-01 | jp-copyright-art13 |
| JP | [Act on Prevention of Transfer of Criminal Proceeds (犯罪による収益の移転防止に関する法律)](https://laws.e-gov.go.jp/law/419AC0000000022) | Act No. 22 of 2007 | fetched | in force version 2026-08-12 | jp-copyright-art13 |
| JP | [Foreign Exchange and Foreign Trade Act (外国為替及び外国貿易法)](https://laws.e-gov.go.jp/law/324AC0000000228) | Act No. 228 of 1949 | fetched | in force version 2026-08-12 | jp-copyright-art13 |
| JP | [Copyright Act (著作権法)](https://laws.e-gov.go.jp/law/345AC0000000048) | Act No. 48 of 1970 | fetched | in force version 2026-06-24 | jp-copyright-art13 |
| CH | [Anti-Money Laundering Act (AMLA)](https://www.fedlex.admin.ch/eli/cc/1998/892_892_892/en) | SR 955.0 | fetched | consolidated 2026-10-01 (DEU, ENG, FRA) | ch-copa-art5 |
| CH | [Anti-Money Laundering Ordinance (AMLO)](https://www.fedlex.admin.ch/eli/cc/2015/791/en) | SR 955.01 | fetched | consolidated 2026-10-01 (DEU, FRA) | ch-copa-art5 |
| CH | [Financial Market Infrastructure Act (FinMIA)](https://www.fedlex.admin.ch/eli/cc/2015/853/en) | SR 958.1 | fetched | consolidated 2024-02-01 (DEU, ENG, FRA) | ch-copa-art5 |
| CH | [Banking Act](https://www.fedlex.admin.ch/eli/cc/51/117_121_129/en) | SR 952.0 | fetched | consolidated 2026-10-01 (DEU, FRA) | ch-copa-art5 |
| CH | [Embargo Act](https://www.fedlex.admin.ch/eli/cc/2002/564/en) | SR 946.231 | fetched | consolidated 2022-01-01 (DEU, ENG, FRA) | ch-copa-art5 |
| CH | [Federal Act on Copyright](https://www.fedlex.admin.ch/eli/cc/1993/1798_1798_1798/en) | SR 231.1 | fetched | consolidated 2025-07-01 (DEU, ENG, FRA) | ch-copa-art5 |
| CH | [FINMA Anti-Money Laundering Ordinance (AMLO-FINMA)](https://www.fedlex.admin.ch/eli/cc/2015/390/en) | SR 955.033.0 | fetched | consolidated 2023-01-01 (DEU, FRA) | ch-copa-art5 |
| CH | [Financial Services Act (FinSA)](https://www.fedlex.admin.ch/eli/cc/2019/758/en) | SR 950.1 | fetched | consolidated 2026-10-01 (DEU, ENG, FRA) | ch-copa-art5 |
| CH | [FINMA Guidance 06/2024: stablecoins](https://www.finma.ch/en/news/2024/07/20240726-m-am-06-24-stablecoins/) | FINMA Guidance 06/2024 (2024-07-26) | link only |  | finma-consent |
| INTL | [FX Global Code](https://www.globalfxc.org/fx-global-code/) | GFXC, FX Global Code | fetched |  | gfxc-terms |
| INTL | [FATF Recommendations (incl. R.15 and R.16 travel rule)](https://www.fatf-gafi.org/en/publications/Fatfrecommendations/Fatf-recommendations.html) | FATF Recommendations | link only |  | unverified |
