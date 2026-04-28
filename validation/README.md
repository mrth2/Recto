# Validation Artifacts

Collection point for the pre-MVP validation phase defined in `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md`.

> Note: the path `docs/supepowers/specs/` above has a typo (`supepowers` → `superpowers` — the correct word is "superpowers"). This is intentional and left as-is per the spec itself to avoid breaking existing references.

## Layout

- `probe-sessions/` - per-session CSV logs from the technical probe. Filename: `YYYY-MM-DD-HH-MM_<lighting>.csv` where `<lighting>` is `morning`, `overhead`, or `backlit`. Columns: `t_ms, drift_pct, confidence, event`.
- `probe-reports/` - per-session 1-page Markdown reports. Filename mirrors the CSV.
- `sentiment-tally.md` - structured tally of concept post comments across all venues. Updated as comments arrive.
- `gate-evaluation.md` - written 14 days after the concept post. Final go / no-go decision against the section 6 gates.
