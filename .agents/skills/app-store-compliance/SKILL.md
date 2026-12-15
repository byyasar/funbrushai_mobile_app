---
name: app-store-compliance
license: LicenseRef-OpenRoots-ORA-2.3
description: >-
  Run an enterprise pre-submission compliance audit on a mobile app project before
  uploading to the Apple App Store or Google Play. Use when the user is about to
  submit, ship, or release an iOS or Android app, when an app was rejected and needs
  a fix plan, when reviewing App Store Review Guidelines or Google Play policy
  compliance, or when the user mentions App Store rejection, Play Console rejection,
  Resolution Center, Data Safety form, privacy nutrition labels, PrivacyInfo.xcprivacy,
  account deletion requirement, in-app purchase rules, or app review.
---

# App Store Compliance Audit

This skill runs a full pre-submission compliance audit against the Apple App Store Review Guidelines and the Google Play Developer Program Policies, then produces a fix plan ranked by severity. Adapted from [mjmirza/app-store-compliance](https://github.com/mjmirza/app-store-compliance).

Set `ROOT` to this skill's directory (`.agents/skills/app-store-compliance`), which contains `agent-os/`, `data/`, `docs/`, `references/`, `scripts/`, and `templates/`. Run commands from the app project root so `./metadata` and `.app-review-readiness.json` stay in the app project.

## When to run it

- Before any upload to App Store Connect or the Play Console.
- After a rejection, to build the exact fix and appeal plan.
- During a release review, as a release blocker gate.

## How to run it

### Step 1. Run the automated compliance guard

```bash
ROOT=".agents/skills/app-store-compliance"
bash "$ROOT/agent-os/hooks/app-store-compliance-guard.sh" .
```

It detects iOS and Android, scans for rejection patterns from `data/rejection-patterns.json`, and prints findings ranked `critical`, `high`, `medium`. It exits `2` when a critical risk is present.

### Step 2. Run Privacy Manifest & Release Audit scripts

```bash
ROOT=".agents/skills/app-store-compliance"
python3 "$ROOT/scripts/validate-privacy-manifest.py" .
python3 "$ROOT/scripts/release-audit.py" .
```

If store metadata is pulled into `./metadata`, also run:

```bash
python3 "$ROOT/scripts/metadata-audit.py" ./metadata
python3 "$ROOT/scripts/release-audit.py" . --metadata ./metadata
```

### Step 3. Load structured references & manual checks

Read the relevant reference files under `$ROOT/references/` and `$ROOT/docs/PRE-SUBMISSION-CHECKLIST.md`:

- `data/rejection-patterns.json` — machine-readable rejection taxonomy.
- `docs/APPLE.md` and `docs/GOOGLE-PLAY.md` — full rejection maps.
- `docs/PRE-SUBMISSION-CHECKLIST.md` — verifiable pre-submission checklist.
- `docs/MISTAKE-PATTERNS.md` — root causes, appeal playbook, and case studies.
- `docs/BY-APP-TYPE.md` and `references/guidelines/by-app-type/` — app-type-specific rules (e.g., kids/family, health).
- `docs/EU-REGULATORY-2026.md`, `docs/GLOBAL-REGULATORY-2026.md`, `docs/PLATFORM-MECHANICS-2026.md` — 2026 legal & platform gates.
- `templates/app-review-readiness.json` — template for `.app-review-readiness.json` manual checks.
- `templates/REVIEW-NOTES-TEMPLATE.md` — template for App Review Notes.

Verify manual checks that static scanning cannot prove:

1. Production backend is live and stays up during review.
2. Working demo account (if login is required) with no blocking 2FA.
3. Apple Privacy Nutrition Labels, `PrivacyInfo.xcprivacy`, and Google Data Safety form match real runtime behavior and all third-party SDKs.
4. Screenshots show the real app in use and match claimed features.
5. Kids / Family / COPPA / KVKK / Age Rating rules are satisfied.
6. In-app account deletion exists if account creation exists (Guideline 5.1.1(v)).

### Step 4. Produce ranked findings & apply fixes

For every finding, output a table row with: pattern ID, platform, cited guideline, severity, concrete fix, and file/setting to change. Order by severity (`critical` -> `high` -> `medium`). Mark every `critical` item as a release blocker. Never report clear while a critical finding stands.
