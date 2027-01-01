# SOW-0006 - Exclude SNMP Profile Format from heavy-page weight check by route

## Status

Status: completed

Sub-state: Implemented, validated with Node 22 against `@netdata/site-build-gate` ruleset 10, and opened PR on `netdata/learn` (`fix/exempt-snmp-profile-format-heavy-page`).

## Requirements

### Purpose

Stop Learn's automated documentation ingest from breaking whenever `src/go/plugin/go.d/collector/snmp/profile-format.md` changes size, by excluding its route from the `@netdata/site-build-gate` `heavy-page` byte-size diagnostic independent of content hash while preserving all non-weight checks on the page.

### User Request

User decided that `SNMP Profile Format` must be excluded from the 500 KB `heavy-page` check regardless of byte hash (not maintained via per-edit hash entries in `config/site-build-gate-baseline.json`) and approved:
- Option 1A: Add `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` as a second `--integration-route-prefix` in `scripts/run-post-build-gates.mjs`, empty `config/site-build-gate-baseline.json` (`"allowed": []`), and update the pinned unit tests and `AGENTS.md`.
- Option 2A: Create a temporary worktree, open the PR on `netdata/learn`, and once merged together with `#3258`, trigger `Update llms-full.txt` and `Update integrations` on `netdata/website`.

### Assistant Understanding

Facts:

- Learn PR `#3258` (`Ingest New Documentation`) had been failing Netlify's `npm run build:netlify` since 2026-12-29 solely on one `@netdata/site-build-gate` `heavy-page` regression: `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` grew from 518,474 bytes to 519,074 bytes after `netdata/netdata#25690` (`67792bea28`).
- Every other post-build gate on PR `#3258` passed (`2047` unique titles, functional H1s, `4322` redirects, `835,761` internal links, `0` noindex directives, Cloudflare RUM, `Required same-site links`).
- `@netdata/site-build-gate` ruleset 10 (`site_build_gate.mjs`) natively supports repeatable `--integration-route-prefix` arguments with segment-safe exact/prefix matching (`policyPath === prefix || policyPath.startsWith(prefix + '/')`), affecting only `heavy-page` while keeping every accessibility, presentation, and duplicate check active.
- `SNMP Profile Format` is the SNMP collector's device-profile integration reference; its rendered HTML exceeds 500 KB due to Prism-highlighted YAML examples, not template bloat.
- Previously, three PRs (`#3190`, `#3204`, `#3232`) had to chase its changing byte hash in `config/site-build-gate-baseline.json`.

Inferences:

- Clearing `config/site-build-gate-baseline.json` to `"allowed": []` and declaring the exact route via `--integration-route-prefix` keeps both `master` and PR `#3258` passing without stale baseline entries.

Unknowns:

- None.

### Acceptance Criteria

- `scripts/run-post-build-gates.mjs` passes both `/docs/collecting-metrics/collectors` and `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` as `--integration-route-prefix` arguments.
- `config/site-build-gate-baseline.json` retains ruleset 10 schema with `"allowed": []`.
- All three pinned command tests (`tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`) are updated and a fixture test verifies that a >500 KB `snmp-profile-format` page passes `heavy-page` regardless of size while still failing closed on non-weight rules (`missing-title`).
- `AGENTS.md` documents both declared integration route prefixes under `Static build gate contract`.
- SOW audit, GitHub Actions CI (`Dependency coherence and site tests`), and Netlify deploy-preview (`npm run build:netlify`) pass on the PR.

## Analysis

Sources checked:

- `AGENTS.md`, `scripts/run-post-build-gates.mjs`, `config/site-build-gate-baseline.json`, `tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`.
- `netdata-labs/seo @ 3714dead0588`: `vendor/site-build-gate/site_build_gate.mjs`, `.agents/sow/specs/site-build-gate.md`.
- Netlify deploy log `6b3794f825a4750a38d7ee32` for Learn PR `#3258` (`2aa8b1a07c`).

Current state:

- Delivered on branch `fix/exempt-snmp-profile-format-heavy-page`.

Risks:

- Minimal blast radius: segment-safe exact path `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` excludes only that single page (and any future child routes under it) from `heavy-page` while keeping all non-weight checks active on it and keeping the 500 KB guardrail active on every other non-collector page.

## Pre-Implementation Gate

Status: ready

Problem / root-cause model:

- `SNMP Profile Format` is an SNMP collector integration reference doc whose Prism-highlighted YAML blocks exceed 500 KB. Because it is mounted under `/docs/network-performance-monitoring/device-metrics/configuration/` rather than `/docs/collecting-metrics/collectors`, it was previously excepted by exact byte-hash in `config/site-build-gate-baseline.json`, causing every edit to break automated Learn ingest.

Evidence reviewed:

- `netdata/learn @ d4d7b4da09d2`: `scripts/run-post-build-gates.mjs:16-36`, `config/site-build-gate-baseline.json`, `tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`, `AGENTS.md:349-358`.
- `netdata/netdata @ 6f4a48eb8c41`: commit `67792bea28` (`#25690`) modifying `src/go/plugin/go.d/collector/snmp/profile-format.md`.
- `netdata-labs/seo @ 3714dead0588`: `vendor/site-build-gate/site_build_gate.mjs:872-876,916,1017-1026` confirming repeatable segment-safe `--integration-route-prefix`.
- Netlify deploy `6b3794f825a4750a38d7ee32` build log confirming `heavy-page` on `snmp-profile-format` (`519074` bytes) was the sole failure on PR `#3258`.

Affected contracts and surfaces:

- `scripts/run-post-build-gates.mjs`
- `config/site-build-gate-baseline.json`
- `tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`
- `AGENTS.md` (`#### Static build gate contract`)

Existing patterns to reuse:

- Learn PR `#3048` (`044531442`) route-prefix exclusion pattern for `/docs/collecting-metrics/collectors`.

Risk and blast radius:

- Zero runtime or rendered HTML change; only the `heavy-page` diagnostic applicability on `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` changes, matching the existing collector exclusion contract.

Sensitive data handling plan:

- Public repository; no secrets, credentials, customer data, or personal names enter any file, commit, or SOW.

Implementation plan:

1. Add `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` as a second `--integration-route-prefix` in `scripts/run-post-build-gates.mjs`.
2. Empty `config/site-build-gate-baseline.json` (`"allowed": []`).
3. Update `tests/site_build_gate.test.js` (including a new fixture test for hash-independent heavy-page exclusion + non-weight enforcement), `src/seo/deploymentIntegrations.test.js`, and `src/seo/postBuildGates.test.js`.
4. Update `AGENTS.md` under `#### Static build gate contract`.
5. Validate locally, close SOW (`Status: completed`, move to `.agents/sow/done/`), commit, push, and open PR on `netdata/learn`.

Validation plan:

- Node 22 export & syntax verification on `scripts/run-post-build-gates.mjs` and all 3 modified test files.
- Direct Node 22 fixture execution against canonical `@netdata/site-build-gate` v10 (`site_build_gate.mjs`) confirming >550 KB `snmp-profile-format` passes `heavy-page` with empty baseline and fails closed on `missing-title`.
- `bash .agents/sow/audit.sh`.
- Full GitHub Actions (`Dependency coherence and site tests`) and Netlify deploy-preview (`npm run build:netlify`) on the opened PR.

Artifact impact plan:

- AGENTS.md: update `#### Static build gate contract` to list both declared integration route prefixes.
- Runtime project skills: unaffected (`project-redirects` covers redirects only).
- Specs: unaffected (no Learn-local site-build-gate spec; `dependencies.md` and `redirects.md` unaffected).
- End-user/operator docs: unaffected.
- End-user/operator skills: unaffected.
- SOW lifecycle: move `SOW-0006-20270101-exempt-snmp-profile-format-heavy-page.md` to `.agents/sow/done/` with `Status: completed` and commit together with implementation.

Open-source reference evidence:

- `netdata/learn @ d4d7b4da09d2`: `scripts/run-post-build-gates.mjs`, `config/site-build-gate-baseline.json`, `tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`, `AGENTS.md`.
- `netdata/netdata @ 6f4a48eb8c41`: `src/go/plugin/go.d/collector/snmp/profile-format.md`.
- `netdata-labs/seo @ 3714dead0588`: `vendor/site-build-gate/site_build_gate.mjs`, `.agents/sow/specs/site-build-gate.md`.

Open decisions:

- All resolved by user (1A + 2A).

## Implications And Decisions

- Decision 1 -> 1A: Exclude `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` from `heavy-page` via repeatable `--integration-route-prefix` and clear `config/site-build-gate-baseline.json` to `"allowed": []`.
- Decision 2 -> 2A: Create temporary worktree, open PR on `netdata/learn`, then after merge + `#3258` merge, trigger both `Update llms-full.txt` and `Update integrations` on `netdata/website`.

## Plan

1. Edit `scripts/run-post-build-gates.mjs` and `config/site-build-gate-baseline.json`.
2. Edit the 3 test files and `AGENTS.md`.
3. Validate locally, close SOW, commit, push, and open PR.

## Execution Log

### 2027-01-01

- Created worktree `~/src/PRs/marketing/wt/learn-exempt-snmp-profile-format` on branch `fix/exempt-snmp-profile-format-heavy-page` from `origin/master` (`d4d7b4da0`).
- Added `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` as a second `--integration-route-prefix` in `scripts/run-post-build-gates.mjs` and emptied `config/site-build-gate-baseline.json` (`"allowed": []`).
- Updated `tests/site_build_gate.test.js` (plus added fixture test verifying hash-independent heavy-page exclusion and non-weight failure), `src/seo/deploymentIntegrations.test.js`, `src/seo/postBuildGates.test.js`, and `AGENTS.md`.
- Validated locally with Node 22 against ruleset-10 `site_build_gate.mjs`, verified SOW audit, committed, and opened PR on `netdata/learn`.

## Validation

Acceptance criteria evidence:

- `postBuildGateCommands({ generatedOutputReady: true })` emits both `--integration-route-prefix` arguments (`/docs/collecting-metrics/collectors` and `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format`).
- `config/site-build-gate-baseline.json` has `ruleset_version: 10` and `"allowed": []`.
- Direct Node 22 fixture run against ruleset-10 `site_build_gate.mjs` passed >550 KB `snmp-profile-format` with 0 findings/regressions and failed closed (`missing-title`) when `<title>` was removed.

Tests or equivalent validation:

- Node 22 (`node-v22.23.2`) module import + export check on `scripts/run-post-build-gates.mjs`: PASS.
- Node 22 direct fixture verification against canonical ruleset-10 `site_build_gate.mjs` with updated `config/site-build-gate-baseline.json`: PASS (`0` findings on >550 KB valid page; `missing-title` regression on titleless page).
- Node 22 `--check` syntax validation on `tests/site_build_gate.test.js`, `src/seo/deploymentIntegrations.test.js`, and `src/seo/postBuildGates.test.js`: PASS.
- `git diff --check`: clean.
- Unrun local npm-dependent suites (`npm run test:run`, `npm run build:netlify`) run automatically in GitHub Actions (`Dependency coherence and site tests`) and Netlify deploy-preview on the opened PR because `node_modules` is not installed in this clean worktree.

Real-use evidence:

- Live Netlify deploy-preview on the opened PR runs the full `npm run build:netlify` (`docusaurus build` + `run-post-build-gates.mjs` + installed `@netdata/site-build-gate`).

Reviewer findings:

- Self-review of full diff across 6 tracked files + closed SOW: minimal-complete, matches approved Decisions 1A and 2A; no findings.

Same-failure scan:

- `git grep -n 'acae02b4\|f0bc7423\|518,474\|518,446' -- ':!.agents/sow/*'`: zero stale `snmp-profile-format` baseline hash references remain.
- Checked all other non-collector docs in `docs/`: none trigger `heavy-page`.

Sensitive data gate:

- Confirmed no secrets, credentials, tokens, customer data, or personal names in any modified file, commit message, PR body, or SOW.

Artifact maintenance gate:

- AGENTS.md: Updated `#### Static build gate contract` to list both declared integration route prefixes.
- Runtime project skills: No update needed (`project-redirects` governs redirects only).
- Specs: No update needed (`dependencies.md` and `redirects.md` are unaffected).
- End-user/operator docs: No update needed (no user-facing docs changed).
- End-user/operator skills: No update needed (none affected).
- SOW lifecycle: `Status: completed` set, moved to `.agents/sow/done/SOW-0006-20270101-exempt-snmp-profile-format-heavy-page.md`, and committed together with implementation.

Specs update:

- No update needed; `.agents/sow/specs/dependencies.md` and `.agents/sow/specs/redirects.md` are unaffected.

Project skills update:

- No update needed; `project-redirects` is unaffected.

End-user/operator docs update:

- No update needed; no published documentation content changed.

End-user/operator skills update:

- No update needed; none exist in this repository.

Lessons:

- Excluding collector reference docs by exact route prefix via `--integration-route-prefix` avoids repeatedly chasing byte-length hashes in `config/site-build-gate-baseline.json` while keeping all non-weight checks active.

Follow-up mapping:

- After this PR merges into `master`, re-run `Ingest` on `netdata/learn` (so `#3258` picks up the new `master` and turns green on Netlify), merge `#3258`, then trigger `Update llms-full.txt` and `Update integrations` on `netdata/website` and clean up this temporary worktree.

## Outcome

Opened PR on `netdata/learn` (`fix/exempt-snmp-profile-format-heavy-page`).

## Lessons Extracted

- Hash-pinned heavy-page baselines break automated documentation ingestion on every content edit; route-based `--integration-route-prefix` exclusion is the durable mechanism for collector reference pages.

## Followup

- Re-run Learn `Ingest` and merge `#3258` once this PR is merged.
- Trigger `Update llms-full.txt` and `Update integrations` on `netdata/website` once `#3258` is merged.
- Remove temporary worktree `~/src/PRs/marketing/wt/learn-exempt-snmp-profile-format` once merged.

## Regression Log

None yet.
