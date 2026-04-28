# Gate Evaluation

Write this 14 days after the concept post is published. Source: `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md` section 6.

**Concept post date:** (fill in when posted)  
**Evaluation date:** (fill in when written, should be ~14 days after post)

## Inputs

- Landing signups: count from Resend audience.
- Pre-order deposits: count from Stripe dashboard ($5 Payment Link).
- Conversion rate: signups / unique visitors from Cloudflare Web Analytics.
- Probe self-test: per-session reports in `probe-reports/`.
- Sentiment: `sentiment-tally.md`.

## Gates

| # | Gate | Status (Green / Yellow / Red) | Evidence |
|---|---|---|---|
| 6.1 | Landing signups (Green 100+, Yellow 30-99, Red <30) | | |
| 6.2 | Pre-order deposits at $5 (Green 10+, Yellow 3-9, Red 0-2) | | |
| 6.3 | Signup conversion rate (Green >=3%, Yellow 1-3%, Red <1%) | | |
| 6.4 | Probe self-test (Green: all 4 criteria per section 5 pass (backlit confidence criterion required); Yellow: 2-3 of 4; Red: <2 or backlit confidence fails) | | |
| 6.5 | Concept post sentiment (Green: Enthusiasm count > all objection categories combined and "when can I buy" appears; Yellow: Mixed — enthusiasm present but matched by objections; Red: Dismissive or silent dominates) | | |

## Decision

- **Green across the board** → start MVP scoped to PRD_RECTO_MVP_Version2.md; positioning locked as instrument-for-indie-Mac-utility-buyers.
- **Mixed** → do not build; extend validation by two weeks; address the weakest gate specifically.
- **Red on landing+concept (6.1, 6.2, 6.3, 6.5)** → shelve or reposition.
- **Red on probe (6.4)** → thesis is broken at sensor layer; shelve.
