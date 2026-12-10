# SOW-0005 - Dependabot coverage for every dependency Learn uses

## Status

Status: completed

Delivered in pull request 3245 (branch `deps/dependabot-coverage`).

## Requirements

### Purpose

Dependabot checks the security of everything Learn uses, wherever that is possible, so that a
vulnerable or outdated component reaches the maintainers as an alert or a pull request instead
of being found by hand.

### User Request

The user asked to update all Learn dependencies to the latest version that works, independently
of Dependabot, and then to declare every dependency Learn uses in a form Dependabot can track,
the way `mermaid` is declared in `package.json`: "The whole point is to have dependabot check the
security of things for us for everything we use, when possible."

### Assistant Understanding

Facts:

- Dependabot alerts and automated security fixes are enabled for the repository (API checked
  2026-12-10).
- Dependabot version updates cover the root npm project, `/.learn_environment` (pip) and GitHub
  Actions (`.github/dependabot.yml`).
- 21 Dependabot alerts are open (3 critical, 10 high, 7 medium, 1 low); every one is a transitive
  npm package in `yarn.lock` (list under Analysis).
- Dependabot's security-update jobs for these alerts fail with `security_update_not_possible`
  (for example the joi job on master at `a21eb38a6`): the fixed version is either blocked by a
  `resolutions` pin in `package.json` or outside the version range the parent package declares.
- No CI workflow runs Learn's own test suites (`npm run test:run`, the ingest pytest suites), so
  a dependency PR that breaks them stays green (pull requests 3221 and 3243).

Inferences:

- All 21 alerts are in build, development-server or test tooling. Learn ships a static site, so
  none of these packages runs in a visitor's browser; the exposure is the build, CI and developer
  machines. The alerts still count: they are supply-chain and developer-machine risks, and while
  they stay open they hide new ones.

Unknowns:

- None that investigation can resolve before the user decides the open items below.

### Acceptance Criteria

- Every dependency surface Learn uses is either tracked by Dependabot or recorded in the spec as
  untrackable, with the reason. Verified by the inventory table in the spec and
  `.github/dependabot.yml`.
- Each tracking-only declaration (a package Learn lists so that Dependabot watches it but does
  not consume directly) is tied to its real use by a check that fails on drift, and CI runs that
  check. Verified by a test that fails when a version is changed in only one place.
- CI runs Learn's own test suites on pull requests, so a dependency PR that breaks them fails.
  Verified by the workflow's steps passing on the pull request and by local negative checks.
  (Revised 2026-12-10: the deliberately failing commit was replaced by local negative checks;
  the ingest pytest suite stays out of CI because 6 of its tests already fail on master, see
  Followup.)
- Every dependency is on the latest version that passes the tests and that its dependents allow.
  Verified by `yarn outdated`, `npm outdated` per sub-project, the PyPI check and the Actions
  release check, with each exception recorded.
- The open Dependabot alerts are closed by fixed versions where the dependents accept one; the
  rest are reported to the user as exceptions (user policy, 2026-12-10), listed in the spec.
  Verified by the alerts API after merge.
- The build, the link gates, all test suites and the Netlify deploy preview pass.

## Analysis

Sources checked:

- `package.json`, `yarn.lock`, `scripts/link-integrity/package.json`,
  `scripts/dep-impact/package.json`, `.learn_environment/ingest-requirements.{in,txt}`,
  `.github/dependabot.yml`, `.github/workflows/*`, `netlify.toml`,
  `src/components/Nedi/assets.js`, `ingest/test_dependency_policy.py`,
  `tests/first_touch_producer_baseline.test.mjs`.
- npm registry, PyPI, nodejs.org release index, endoflife.date (Python), GitHub releases of each
  pinned action, the Dependabot alerts API and the security-update job logs (all 2026-12-10).

Current state (master `a21eb38a6`):

| Surface | Tracked by Dependabot | Behind latest |
|---|---|---|
| Root npm project | yes (version + security) | `vite` 8.4.2, `@testing-library/user-event` 14.6.15, `posthog-docusaurus` 2.1.0 (pull request 3221) |
| `resolutions` pins (js-yaml, joi, nanoid, svgo, http-proxy-middleware) | alerts yes, fixes no | joi 17.13.8 (fix 17.13.9), http-proxy-middleware 2.0.10 (fix 2.0.12); the major versions above them are excluded by their dependents (Docusaurus 3.10.2 requires js-yaml ^4 and joi ^17; webpack-dev-server http-proxy-middleware ^2; postcss nanoid ^3; @svgr/plugin-svgo svgo ^3) |
| `scripts/link-integrity` | no | parse5 8.0.1 → 8.1.1 |
| `scripts/dep-impact` | no | playwright 1.64.0 → 1.65.2 |
| Python ingest packages | yes (minor/patch grouped) | certifi, charset-normalizer, idna, pycparser (patch); cryptography 50 → 51, python-dateutil 2.9 → 4.0 (major) |
| GitHub Actions | yes | setup-node 7.1.0 → 7.2.0 (pull request 3243) |
| Node.js (`netlify.toml:7`, two workflows) | no | 22.23.3 → 22.24.0 (security release 2026-12-07); Node 24 and 26 are newer LTS lines |
| npm (`netlify.toml:7`) | no | 10.9.9 → 10.9.11 |
| Python runtime (`3.13` in two workflows) | no | 3.13 supported until 2029; 3.14, 3.15 exist |
| Nedi CDN libraries (`src/components/Nedi/assets.js`) | no | mermaid 12.2.0 (package.json already 12.4.1), turndown 7.2.4 → 7.2.5, @viz-js/viz 3.31.0 → 3.32.0, markdown-it, turndown-plugin-gfm |

Open alerts, by package (path through the tree, fixed version):

- websocket-driver 0.7.5 (Docusaurus → webpack-dev-server → sockjs; fixed 0.8.0–0.8.3): 1
  critical, 7 high.
- tinypool 1.1.1 (Docusaurus core; fixed 2.1.1/2.1.2): 2 critical.
- joi 17.13.8 (Docusaurus utils-validation; fixed 17.13.9, blocked by our own `resolutions` pin): 1 high.
- http-proxy-middleware 2.0.10 (webpack-dev-server; fixed 2.0.11/2.0.12, blocked by our own pin): 1 high, 1 medium.
- serialize-javascript 6.0.2 (Docusaurus bundler plugins; fixed 7.x): 1 high, 1 medium, 1 low.
- css-what 6.2.2 (css-select via svgo, cheerio, renderkid; fixed 8.1.0): 3 medium.
- postcss-selector-parser 6.0.10 (one copy; fixed 6.1.5): 1 medium.
- uuid 8.3.2 (sockjs; fixed 11.1.1): 1 medium.

Risks:

- Forcing a fixed version outside the range a parent declares can break the build or the dev
  server. Each forced version needs the build, the dev server and the tests to pass.
- Tracking-only declarations drift silently unless a check ties them to the real use; mermaid
  already drifted (package.json 12.4.1, Nedi CDN 12.2.0).
- Some surfaces have no advisory feed: Dependabot raises no security alert for the Node.js or
  Python runtimes even when tracked; tracking keeps them on the latest patch release instead.

## Pre-Implementation Gate

Status: ready (decisions recorded under Implications And Decisions)

Problem / root-cause model:

- Dependabot sees only standard manifests in the directories it is configured for. Two npm
  sub-projects are not configured; runtimes and CDN links live in files it does not read.
- Where Dependabot does see a vulnerable package, it cannot fix it because the fix is outside the
  ranges in `package.json` `resolutions` or in the parent's manifest; it reports
  `security_update_not_possible` and stops, so alerts accumulate.
- CI does not run the repository's own tests, so dependency PRs that break them look green.

Evidence reviewed:

- Listed under Analysis. Job log of the failing joi security update on master `a21eb38a6`.

Affected contracts and surfaces:

- `.github/dependabot.yml`, `.github/workflows/` (new test job), `package.json`, `yarn.lock`,
  the two sub-project manifests and lockfiles, `.learn_environment/` requirement files,
  `netlify.toml`, `src/components/Nedi/assets.js` and its tests, the dependency-policy and
  first-touch tests, `AGENTS.md` (validation commands), a new spec for dependency tracking.

Existing patterns to reuse:

- `swagger-ui-dist` served from `node_modules` (pull request 3141): one source of truth, no
  drift.
- The `resolutions` block for patched versions inside a major (pull request 2997).
- The existing Dependabot groups (minor and patch per family).
- `tests/dependency_authority.test.js` for checks that tie manifests together.

Risk and blast radius:

- Production build and every page (Docusaurus, webpack, PostCSS changes).
- The Ask Nedi page (CDN libraries), if they move.
- CI time (a new test job on every pull request).
- Ingest (Python runtime packages, the two Python majors).

Sensitive data handling plan:

- No secrets, credentials or customer data are involved; alert and package names are public.

Implementation plan (subject to the decisions below):

1. CI test job: run `npm run test:run`, the link-checker tests and the ingest pytest suites on
   pull requests; fix or record the five site tests that already fail on master.
2. Dependabot configuration: add `scripts/link-integrity` and `scripts/dep-impact`, and the
   entries chosen for the runtimes.
3. Tracking-only declarations plus drift checks: runtimes and Nedi libraries, per decisions.
4. Replace the exact-version Actions list in `ingest/test_dependency_policy.py` with a rule that
   every action is pinned to a full commit with a version comment.
5. One-time update to the latest working versions, including the alert fixes, the posthog test
   fixes from pull request 3221, setup-node 7.2.0, the sub-projects and the Python packages.
6. Validation, spec, AGENTS.md, pull request; ask the reviewer to close 3221 and 3243 as
   superseded.

Validation plan:

- `npm run build:netlify`, the same-site link check, `npm run test:run`, `npx vitest run`,
  link-checker tests, ingest pytest, dev server start-up (`npm start`) for the
  webpack-dev-server changes, the Ask Nedi page on the deploy preview, the alerts API after merge.

Artifact impact plan:

- AGENTS.md: validation commands updated for the CI test job.
- Runtime project skills: a `project-dependencies` skill if the update procedure proves
  reusable; decided at close.
- Specs: new `.agents/sow/specs/dependencies.md` with the inventory and the tracking rules.
- End-user/operator docs: none; Learn readers are not affected.
- End-user/operator skills: none.
- SOW lifecycle: one SOW, one pull request; closed in the pull request.

Open-source reference evidence:

- None; registry metadata and the installed packages' manifests were enough.

Open decisions: see Implications And Decisions.

## Implications And Decisions

User policy (2026-12-10, verbatim):

> 1. dependabot must track as much as possible
> 2. normal updates within the ranges accepted, must happen
> 3. bring to me only the rest. Remove the noise. Do all the trivial updates, test everything and
>    inform me only of the exceptions (the currently open security issues, because we can't update
>    yet)

The user delegated every choice inside this policy; only exceptions go back to the user. The
earlier numbered decision list is superseded. Applied as follows:

1. Tracking (policy 1):
   - Dependabot npm entries for `scripts/link-integrity` and `scripts/dep-impact`.
   - Node.js: the dev container is built from `.devcontainer/Dockerfile` (`FROM node:<version>`),
     a real use that the Dependabot `docker` ecosystem tracks; a test keeps `netlify.toml`,
     `static.toml`, the workflows and the Dockerfile on one version.
   - npm: follows Node. Every Node 22 release from 22.23.3 to 22.24.0 bundles npm 10.9.9
     (nodejs.org release index), so the separate `NPM_VERSION` pin is dropped and Netlify uses
     the npm bundled with `NODE_VERSION`. npm 10.9.11 exists but is not bundled with any Node
     22 release; a separate npm pin is a version Dependabot cannot track (policy 1), so npm
     takes the version its runtime ships and moves when Node.js does.
   - Python runtime: the workflows request `3.13`, which `setup-python` resolves to the newest
     3.13 patch on every run, so patches need no tracking; a minor upgrade is a major-type change
     and stays an exception. Recorded in the spec as untracked by Dependabot.
   - Nedi CDN libraries: declared in `package.json` so Dependabot tracks them (alerts included);
     a test requires each CDN URL to name the installed version and each integrity hash to match
     the installed file. The CDN delivery stays as is.
2. Updates within the ranges the dependents accept (policy 2): the whole lockfile refreshed
   inside its ranges; `resolutions` raised to the newest version the dependents allow (joi
   17.13.9, http-proxy-middleware 2.0.12, js-yaml 4.3.3); the dead `gray-matter` resolution
   removed (nothing depends on `gray-matter`); sub-projects, Python packages (including
   cryptography 51 and python-dateutil 4, both allowed by their dependents), GitHub Actions,
   Node 22.24.0 and the Nedi CDN libraries to the newest version within their current major.
3. Tests (policy 3, "test everything"): CI runs the repository's own test suites on pull
   requests, so Dependabot pull requests and the drift checks are tested; suites already failing
   on master are repaired.
4. Exceptions reported to the user: alerts whose fix is outside the ranges the dependents declare
   (websocket-driver, uuid, tinypool, serialize-javascript, css-what, and the
   `@tailwindcss/typography` copy of postcss-selector-parser), plus anything that fails tests.
5. Out of scope: the `.bak` workflow files (not dependencies).

## Plan

See the implementation plan in the gate.

## Execution Log

### 2026-12-10

- Analysis and inventory; branch `deps/dependabot-coverage` from master `a21eb38a6`.
- Compatibility analysis per lockfile entry: for each of the 1,731 `yarn.lock` entries, the newest
  published version satisfying every range its dependents declare. 267 entries were behind it
  (217 patch, 49 minor, 1 major allowed by a `*` range); the `resolutions` values were below the
  newest version their dependents allow (joi, http-proxy-middleware, js-yaml 4); nothing depends
  on `gray-matter` any more. For blocked alerts, each parent was checked at its newest allowed
  version: all still declare the vulnerable range (listed in the spec as known exceptions).
- User policy recorded (Implications And Decisions); SOW moved to `current/`.
- Dependabot: npm blocks for both sub-projects, docker block for `/.devcontainer`.
- Node.js 22.24.0 (security release 2026-12-07) in `netlify.toml`, `static.toml`, two workflows
  and the new `.devcontainer/Dockerfile`; `NPM_VERSION` removed (22.24.0 bundles npm 10.9.9).
- setup-node 7.2.0 in every workflow (same commit as pull request 3243).
- `yarn upgrade` inside the declared ranges; resolutions joi 17.13.9, http-proxy-middleware
  2.0.12, js-yaml 4.3.3; `**/gray-matter/js-yaml` removed. Re-running the analysis afterwards:
  no entry is below its newest allowed version (three apparent ones were a stale registry
  listing and a maintainer `latest` tag held at get-intrinsic 1.3.0).
- parse5 8.1.1 (link checker), Playwright 1.65.2 (dependency-impact checker).
- Python lock regenerated with `--upgrade`: certifi, charset-normalizer, idna, pycparser,
  cryptography 51.0.1, python-dateutil 4.0.0 (six dropped, tzdata added).
- Ask Nedi CDN libraries declared in `package.json`; `scripts/nedi-cdn-assets.mjs` rewrites URL
  and integrity from the installed packages (jsDelivr bytes verified identical for all five);
  mermaid 12.4.1, @viz-js/viz 3.32.0, turndown 7.2.5.
- Tests: Actions pin test now checks the pin form instead of an exact (stale) list; dependency
  authority test covers the new Dependabot blocks and resolutions; Node drift test; Nedi CDN
  drift test; posthog-docusaurus 2.1.0 baseline (the route module no longer duplicates the
  landing pageview that `posthog.init` records); jsdom 31 CSS serialization in the Nedi and
  Grid tests.
- New workflow `.github/workflows/dependency-coherence.yml` runs the dependency tests on pull
  requests.
- Spec `.agents/sow/specs/dependencies.md`; README, FIRST-TOUCH-ATTRIBUTION.md and AGENTS.md
  updated.

## Validation

Local, Node.js 22.24.0, after all changes:

- `npm run build:netlify`: exit 0 with every post-build gate (one stale site-build-gate baseline
  entry for the SNMP profile page predates this change: the baseline lists both sizes).
- `npm run test:run` with the build present: vitest 36 files, 508 passed, 1 skipped, 0 failed
  (master: 5 failed plus `redirectGraph` without a build); node runners first-touch 26,
  indexnow 64, swagger 3, dependency-authority 4, site-build-gate 4, non-production-headers 3,
  all passing.
- Link checker `node --test tests/link_integrity.test.mjs`: 34 passed.
- Ingest pytest (Python 3.13): master's lock and master's tests 139 passed, 7 failed; the new
  lock with master's tests fails the same 7 (no change from the Python updates); the final tree
  140 passed, 6 failed. The seventh was `test_dependency_policy` (the stale exact Actions list),
  fixed here; the 6 remaining are `test_seo_grid_generation` recovery tests, unrelated to
  dependencies (reported to the user).
- Negative checks: an unpinned action fails the pin test; a Dockerfile-only Node change fails the
  Node drift test; a CDN version differing from the installed package fails the Nedi test.
- Real use: rendered Ask Nedi page loads mermaid 12.4.1, viz 3.32.0, turndown 7.2.5 with the new
  hashes; a rendered integration grid keeps separate left/right radii; `docusaurus start`
  compiles, serves pages (200) and accepts the live-reload WebSocket (101).
- Dependency-impact calibration not run locally (it creates git worktrees); the advisory
  dependency-impact job ran the updated checker on the pull request and passed (no rendered
  or visual difference between master and the pull request).
- Pull request 3245 CI: every check passed, including the new workflow, the Netlify build, the
  rendered link jobs and the dependency-impact comparison.
- Deploy preview, headless browser on `/docs/ask-nedi`: all five jsDelivr files return 200 with
  their integrity hashes (no integrity errors), markdown-it, mermaid, viz and turndown globals
  are present, the chat input renders. Only console error: `/cdn-cgi/rum` 404, expected on
  previews (README).

Reviews (bots on pull request 3245), each verified against the code:

- cubic: unparseable jsDelivr URLs were skipped silently (fixed: the checker and `--write`
  reject them, test added); integrity-only drift untested (test added); SOW severity counts
  (fixed: 10 high, 7 medium); ingest count 7 vs 6 (fixed above); npm 10.9.11 unrecorded
  (recorded under decision 1); the Actions pin comment overstated what the test checks
  (comment narrowed); the Node drift test listed two workflows (now scans every workflow);
  README overstated the CDN test (narrowed to jsDelivr URLs).
- CodeRabbit: CI ran only the dependency tests (fixed: the workflow runs every vitest file
  except the build-dependent redirect graph, which the Netlify post-build gate covers, plus all
  node suites); `setup-python` could use a cached older 3.13 patch (fixed: `check-latest: true`
  in both Python workflows).

Security review (automated, after push): the lockfiles resolved every package from a registry
mirror configured in the workstation's `~/.npmrc` (all 1,745 `yarn.lock` URLs and the six
sub-project URLs; master had none). Fixed by pointing them back at `https://registry.npmjs.org/`
and verified by fresh installs with empty caches restricted to that registry: every tarball
matched its lockfile integrity hash. A test now rejects any other registry host in the three
lockfiles (fails on a single mirror URL).

Same-failure search: exact-version assertions on dependencies (`2.0.5`, `22.23.3`, `10.9.9`,
action lists) were the root of the stale tests; remaining exact assertions are deliberate
(`resolutions` values, `@docusaurus/faster` and search-local exact pins, the posthog version
baseline) and are updated together with their pins.

Sensitive data gate: the changes and this SOW contain package names, versions, public alert
numbers and public URLs only; the PostHog key in `docusaurus.config.js` is a public client key
and was not added or copied.

Artifact maintenance gate:

- AGENTS.md: dependency workflow pointer added under Project-specific commands.
- Runtime project skills: none added; the update procedure is captured by the spec, the tests
  and the script, and has run once.
- Specs: new `.agents/sow/specs/dependencies.md`.
- End-user/operator docs: README (Node version, Nedi CDN rule, npm and Playwright notes),
  FIRST-TOUCH-ATTRIBUTION.md (Node version). Learn readers are not affected.
- End-user/operator skills: none exist for this repository.
- SOW lifecycle: completed and moved to `done/` in the pull request.

## Outcome

Dependabot tracks every npm project, the Node.js runtime and the Ask Nedi CDN libraries; every
dependency is on the newest version its dependents accept; CI runs the site test suites and the
coherence checks on every pull request. Alerts 584, 590, 585 and one copy of 571 are fixed by
the updates; the alerts whose fix no dependent accepts are reported to the user and listed in
the spec.

## Lessons Extracted

- Dependabot version updates never refresh transitive lockfile entries; without a periodic
  in-range re-resolve, the lockfile ages (267 of 1,731 entries were behind).
- A `resolutions` pin blocks Dependabot's own security fix for that package
  (`security_update_not_possible`); pins must be raised by hand to the newest allowed version.
- A local registry setting (`~/.npmrc`) is written into every lockfile `resolved` URL on
  install; lockfiles need a host check.
- Exact-version assertions in tests go stale on the next update; check the pin form or the
  coherence between declarations instead.

## Followup

- Ingest `test_seo_grid_generation` (6 tests failing on master, unrelated to dependencies): not
  part of this SOW; reported to the user as an exception for a decision.
- Open alerts whose fix is outside every range the dependents declare: reported to the user;
  they clear when Docusaurus and @tailwindcss/typography release versions that accept the fixes.
- Pull requests 3221 and 3243: superseded by 3245; noted in the pull request for their reviewer.

## Regression Log

None yet.
