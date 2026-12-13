---
name: adr
description: Record an architecture decision (plugin chosen or rejected, structural choice) in docs/decisions/ so future sessions do not re-litigate it. Use after a design is approved or when a non-obvious choice is made.
---

# /adr <title>

1. List `docs/decisions/` and take the next number (`NNNN-kebab-title.md`).
2. Copy `docs/decisions/TEMPLATE.md`; fill every section briefly. Alternatives considered and why they lost are the most valuable part.
3. Add a row to `docs/decisions/README.md`.
4. A decision is changed by a new ADR that supersedes the old one; set the old one's status to `Superseded by NNNN`. Do not rewrite history.
