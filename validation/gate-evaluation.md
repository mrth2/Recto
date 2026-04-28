# Gate Evaluation

Write this 14 days after the concept post is published. Source: `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md` section 6.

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
| 6.4 | Probe self-test (Green: all 4 criteria pass with backlit confidence required; Yellow: 2-3 of 4; Red: <2 or backlit confidence fails) | | |
| 6.5 | Concept post sentiment | | |

## Decision

(Green across the board / Mixed / Red on landing+concept / Red on probe - circle one and write the consequence.)
