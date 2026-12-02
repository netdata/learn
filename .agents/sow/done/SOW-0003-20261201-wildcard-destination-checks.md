# SOW-0003 - Make the same-site link check follow redirects

## Status

Status: completed

Sub-state: delivered in the same pull request as SOW-0002, at the user's request.

## Requirements

### Purpose

The required same-site link job must fail a link that ends on a missing page, even when the link's
first address matches a redirect rule.

### User Request

The SOW-0002 reviews found that the job accepted any link matching a redirect source. The user
decided (2026-12-01): "fix the link-check script in this PR".

### Assistant Understanding

Facts:

- `scripts/link-integrity/check.mjs` `checkSameSite` treated a link as existing when its path
  matched any redirect source (`redirectMatches` over `redirect_sources`). Where the redirect led
  was never checked, and fragments on redirected links were never checked.
- Example: with SOW-0002's `/docs/snmp-traps/*` wildcard, a mistyped link to
  `/docs/snmp-traps/quik-start` passed, although it redirects to a missing page.
- The Netlify post-build gate (`scripts/verify-rendered-links.js`) separately fails any rendered
  link to a redirect source; the standalone job is the required GitHub check.
- Both inventories in `.github/workflows/rendered-link-integrity.yml` are built by the pull
  request's own checker (it copies `scripts/link-integrity/` before switching to the merge base),
  so fresh runs always carry the new field; older inventory files are still accepted by the advisory
  jobs (decision 3).

Inferences:

- None.

Unknowns:

- None.

### Acceptance Criteria

- A link whose redirect ends on a missing page is reported as `missing-path`, with the final path.
- A fragment on a redirected link is checked against the final page.
- Redirect cycles and over-long chains are reported, the first matching rule wins, and redirects to
  another host are not checked here.
- The real Learn build passes the job with no new findings.

## Analysis

Sources checked:

- `scripts/link-integrity/check.mjs` (`parseRedirectSources`, `redirectMatches`, `checkSameSite`,
  `validateInventory`), `tests/link_integrity.test.mjs`, `.github/workflows/rendered-link-integrity.yml`.

Current state:

- See Facts.

Risks:

- Following redirects could expose existing links that resolve to missing pages and turn the
  required job red for unrelated pull requests. Checked against a full build: no such links.

## Pre-Implementation Gate

Status: ready

Problem / root-cause model:

- The job used redirect sources as proof of existence instead of resolving them.

Evidence reviewed:

- The files listed under Sources checked.

Affected contracts and surfaces:

- The inventory JSON (new `redirect_rules` array, required only by the same-site check;
  `redirect_sources` kept), the same-site
  job's findings (new optional `resolved_path`), and its tests. The cross-site and third-party jobs
  do not read `redirect_rules`; the shared inventory validator they use still requires
  `redirect_sources`. The host comparison now ignores a trailing root dot, so a link to
  `learn.netdata.cloud.` is classified as same-site rather than cross-site, so the advisory
  cross-site report no longer lists such links; a test covers this classification.

Existing patterns to reuse:

- The existing redirect pattern syntax (`*`, `:name`), `normalizeUrlPath`, `decodeFragment` and the
  rendered route map.

Risk and blast radius:

- The required GitHub check for every Learn pull request. Mitigated by the full-build run below.

Sensitive data handling plan:

- Code and test fixtures only; no data from outside the repository.

Implementation plan:

1. Parse redirect rules with their targets in file order (`parseRedirectRules`).
2. Resolve each same-site link through the rules to a rendered page (`resolveSameSitePath`).
3. Report missing destinations, missing fragments at the destination, and cycles.
4. Tests for each case; run the job against a real build.

Validation plan:

- `node --test tests/link_integrity.test.mjs`; inventory and same-site job on a full
  `npm run build:netlify` output.

Artifact impact plan:

- `AGENTS.md`: link integrity contract unchanged (it already requires same-site links to resolve to
  an existing rendered path and fragment); commands section names the checker's tests.
- Runtime project skills: `project-redirects` names the new check.
- Specs, end-user/operator docs and skills: unaffected; CI-internal behavior.

Open decisions:

- None.

## Implications And Decisions

1. User decision (2026-12-01): fix the same-site checker in this pull request.
2. Review fixes (2026-12-01): exact rules match with or without a trailing slash, as Netlify does;
   wildcard captures stay decoded path data and are never re-parsed as a URL, so an encoded `?` in
   a link cannot drop part of its path; a destination fragment on a rule replaces the link's
   fragment; patterns compile once per inventory, and `redirectMatches` uses the same matcher as the
   resolver. Later PR-review fixes: parameter rules also match either trailing slash; captures are
   substituted before dot segments are removed, as Netlify does; `//host/path` destinations are
   their host; a same-host destination on a non-default port is reported.
3. Inventory contract: `redirect_rules` is optional in `validateInventory`, so the advisory
   cross-site and third-party jobs still accept inventories built before this change; only the
   same-site check requires it and fails with a clear message without it. The schema identifier
   stays `netdata-rendered-link-inventory-v1` because the change only adds a field.
4. The graph verifier's related gap (a page renamed under a wildcard's target prefix makes the
   wildcard alias take two hops) was not part of that decision; it is tracked in SOW-0004.

## Plan

As in the Pre-Implementation Gate.

## Execution Log

### 2026-12-01

- Added `parseRedirectRules`, `resolveSameSitePath` and the `redirect_rules` inventory field;
  `checkSameSite` now resolves every same-site link to its final page and checks the fragment there.
- Updated the fixture whose redirect pointed at a page that did not exist, and added tests.

## Validation

Acceptance criteria evidence:

- `tests/link_integrity.test.mjs` (as of the commit that closes the seventh-review fixes): 34 pass,
  including the new cases: a wildcard to a missing page
  (reported with its final path), a redirect whose target lacks the fragment, a two-hop chain that
  ends on a page, a cycle, a redirect to another host, first-match ordering, trailing-slash
  matching of exact rules, an encoded `?` inside a wildcard capture, a destination fragment on a
  rule, an inventory without `redirect_rules`, parameter rules with either trailing slash, dot
  segments removed after capture substitution, protocol-relative destinations, a named `:splat`
  parameter, a same-host destination on a non-default port judged against its own scheme
  (reported, like a direct link), and a chain whose eleventh hop leaves the site (reported).
- Full `npm run build:netlify` output: inventory of 2,047 HTML files; same-site job
  `checked=50157 failures=0`.

Tests or equivalent validation:

- As above; `npx vitest run src/seo` still passes.

Real-use evidence:

- The full-build run above is the job's real input.

Reviewer findings:

- Raised by the SOW-0002 reviews; this SOW is the fix.

Same-failure search:

- Before this change, matching `redirect_sources` was the only existence shortcut in
  `checkSameSite`; it is gone. The cross-site and third-party jobs do not use redirect rules.

Sensitive data gate:

- Code and synthetic fixtures only.

Artifact maintenance gate:

- AGENTS.md: the commands section now names the standalone checker's install and test commands.
- Runtime project skills: `project-redirects` updated.
- Specs: `.agents/sow/specs/redirects.md` (added by SOW-0002) records the same-site guarantee this
  SOW enforces, including the hop limit and that a redirect leaving Learn ends the check.
- End-user/operator docs: unaffected; no published page changes.
- End-user/operator skills: none exist.
- SOW lifecycle: completed in `done/` in the pull request that carries the work; SOW-0004 opened
  for the verifier gap.

Specs update:

- As above.

Project skills update:

- `project-redirects` validation checklist names the same-site job.

End-user/operator docs update:

- None, as above.

End-user/operator skills update:

- None exist.

Lessons:

- A redirect source is not evidence that a link works; only its rendered destination is.

Follow-up mapping:

- Graph verifier overlap check: tracked in SOW-0004.

## Outcome

The required same-site job now fails links that redirect to missing pages or fragments.

## Lessons Extracted

- Recorded in `.agents/skills/project-redirects/SKILL.md`.

## Followup

- SOW-0004.
