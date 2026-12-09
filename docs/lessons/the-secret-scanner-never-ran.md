---
id: lesson-scanner-never-ran
title: The secret scanner failed before it scanned anything
status: active
owner: hematenergi
last-verified: 2026-12-09
tags: [security, secrets, ci, gitleaks]
---

# The secret scanner failed before it scanned anything

## Symptom

Every push to an organisation-owned adopter repository mailed "Run failed: docs".
`docs-check` passed; `secrets` failed within seconds.

## Root cause

`gitleaks/gitleaks-action@v2` requires a licence key for organisation accounts.
Fragment's own repository is a personal account, so the job passed here and the
requirement was never seen. The red job also meant no secret scan had run.

## Rule

**A shipped CI job must not depend on something only the template's own account
type gets for free.** Run the scanner program, pinned by version and checksum.
A job that is always red is not a check: read why it failed the first time.
