# SOW-0002 - Redirect dead Learn URLs that backlinks, assistants and crawlers still request

## Status

Status: completed

Sub-state: rules merged into the pull request, validated by the build gates, tests and the deploy
preview.

## Requirements

### Purpose

Recover the search and AI-answer value of dead Learn URLs: links from other sites, and old Learn
pages that AI assistants and crawlers keep requesting, should land on the page that covers the
subject today.

### User Request

The SEO team asked (2026-12-01) for 301 redirects on learn.netdata.cloud for the unfixed rows of
their backlink reclamation sheet. The user then asked to find other Learn 404s or redirects needed,
using the SEO evidence server.

### Assistant Understanding

Facts:

- The sheet listed 9 unfixed Learn URLs with backlinks.
- The SEO evidence server listed 4 more dead Learn URLs with live backlinks and 285 dead addresses
  requested by assistants, crawlers or people (Cloudflare and analytics, 2026-10-30..2026-11-26).
- The SNMP Traps section had moved under Network Performance Monitoring. Only its root and, through
  one generated rule, `/snmp-trap-profile-format` were redirected; the other 16 subpages answered
  404.
- Existing `&amp;` authentication rules redirected to an address still containing `&amp;`, which
  answered 404.

Inferences:

- Many requested addresses are real former Learn pages that assistants learned in training; serving
  a 404 loses the answer.

Unknowns:

- None.

### Acceptance Criteria

- Every new rule answers 301 to a rendered page in one hop on the deploy preview.
- The redirect graph, rendered-link and site gates pass on a Node.js 22 build.
- The SNMP Traps inventory is pinned in the policy and verified like Network Flows.

## Analysis

Sources checked:

- SEO evidence server: `read-links aspect=to_fix`, `read-pages aspect=dead_with_links`,
  `read-pages aspect=requested`, and Cloudflare 404 facts by referer.
- This repository's history: `docs/` paths, slug and `learn_link` frontmatter, earlier redirect rules.
- The live sitemap and live HTTP answers of every candidate.

Current state:

- 289 candidate addresses were classified: 68 former pages, 165 guessed, 33 `/docs/agent/` prefix
  paths, 13 SNMP Traps pages, 7 `&amp;` paths, 3 noise.
- Cloudflare showed 1,886 dead `/docs/agent/` paths since 2026-09-01: 300 of them have a live page
  at `/docs/<path>`; 1,554 do not (mostly scanner probes and very old collector pages); the saved
  working data does not classify the remaining 32. The 302-rule batch is those 300 plus two
  `/docs/agent/` addresses from the requested-pages list whose stripped path is live.

Risks:

- A wildcard over `/docs/agent/` would turn the 1,554 paths into redirects ending on a 404 and
  revive the retired `/docs/agent/zh/*` class.

## Pre-Implementation Gate

Status: ready

Problem / root-cause model:

- Pages moved or were removed without redirects (section relocations, category removals, the old
  `/docs/agent/` tree), and an earlier `&amp;` wildcard only decoded the first escaped segment.

Evidence reviewed:

- See Analysis. Rule locations: the `&amp;` wildcard in the "HTML-escaped ampersands (2026-10-31)"
  block of `static.toml`; the SNMP Traps root rule next to `/docs/security`.

Affected contracts and surfaces:

- `static.toml`, the static section of `netlify.toml`, `config/redirect-policy.json`,
  `scripts/verify-redirect-graph.js`, `src/seo/redirectGraph.test.js`,
  `src/seo/renderedLinks.test.js`. No page content changes.

Existing patterns to reuse:

- Earlier backlink batches (dated comment blocks in `static.toml`), the Network Flows policy
  inventory, and the generator's static-wildcard subsumption.

Risk and blast radius:

- Redirect rules only. Wrong targets would send visitors to an unrelated page; the gates and the
  preview check cover rendering and hops, and every target was reviewed for subject.

Sensitive data handling plan:

- Evidence is URL paths and aggregate request counts; no visitor, customer or credential data is
  recorded.

Implementation plan:

1. SNMP Traps: bounded wildcard, policy inventory, verifier generalised to both section moves, tests.
   Measured scope: the section had 18 pages before the move (`7c5a43854^`), all pinned in the policy
   and checked to land on a rendered page in one hop; Cloudflare's requested addresses under the old
   prefix were those pages. Beyond them the wildcard aliases pages added later under the new prefix,
   and sends unknown children to the new prefix, where they 404 as they did before the rule.
2. Exact rules for backlinks, former pages and `/docs/agent/` paths; favicon rules.
3. `&amp;` fixes placed before the existing authentication wildcard.
4. Mirror the static section into `netlify.toml`.

Validation plan:

- `npm run build:netlify` (Node.js 22), `npx vitest run src/seo`, ingest redirect tests, and a
  deploy-preview check of every new rule.

Artifact impact plan:

- `AGENTS.md`: Project Skills Index lists the new skill.
- Runtime project skills: `project-redirects` added from this SOW's lessons.
- Specs, end-user/operator docs and skills: unaffected (no page or operator workflow changes).

Open decisions:

- Resolved; see Implications And Decisions.

## Implications And Decisions

User decisions (2026-12-01):

1. Scope B: backlink URLs plus former Learn pages confirmed in history. The 165 guessed URLs are not
   redirected in this batch.
2. SNMP Traps: policy inventory plus bounded wildcard, like Network Flows.
3. `/docs/agent/<path>`: exact rules only, after the wildcard measurement above.
4. Learn targets for Docker, Proxmox VE, AWS Kinesis and TimescaleDB (not the www integration pages).
5. Favicon rules: yes.

6. SOW record (user decision 2A, 2026-12-01): the redirect implementation was committed before
   this repository had a SOW system; the user then asked for the bootstrap and for this SOW to be
   added to the same pull request. The SOW therefore closes in a later commit of that pull request
   than the implementation, an explicit exception to the one-commit rule in `AGENTS.md`.

Target choices made within those decisions: removed collectors go to `/docs/collecting-metrics`
(as the policy already does for `energid`); developer internals go to the developer corner; removed
Prometheus-exporter integrations go to the generic Prometheus endpoint page; `/contribute/license`
(the former Contributor License Agreement page) goes to the contributing page.

## Plan

As in the Pre-Implementation Gate.

## Execution Log

### 2026-12-01

- Added 381 exact rules (9 backlinks, 68 former pages, 302 `/docs/agent/` paths, 2 favicon; 329 of
  them start with `/docs/agent/`: the 302-rule batch, which includes 63 under
  `/docs/agent/network-performance-monitoring/snmp-traps/`, plus 27 among the backlink and former-page
  rules), 5
  `&amp;` rules (4 for authentication, 1 notifications exception from the fourth review round) and
  the SNMP Traps wildcard; removed the one generated rule it covers.
- Generalised the section-move check in `scripts/verify-redirect-graph.js`; review fix: uniqueness is
  checked on normalised full source paths.

## Validation

Acceptance criteria evidence:

- Deploy preview of the pull request at commit `82fe87647` (the same files as `69c62a929`, which only rewrote its message), after the last rule change (the seventh-review targets): 407 checks (382 new exact rules, 8 `&amp;` paths, 17 SNMP
  Traps pages), each 301 to the expected target and 200 after one hop; 0 failures.
- Build gates: 4,319 redirects verified, 60 historical routes of relocated sections, rendered links
  clean, site gate clean against its baseline.

Tests or equivalent validation:

- Final state (the commit that records this line, after the tenth review and its PR-bot round;
  redirect rules unchanged since the deploy-preview check above): `npm run build:netlify` passes
  (4,319 redirects, 60 historical routes); same-site job on the full build: 50,251 links, 0
  failures; `node --test tests/link_integrity.test.mjs`: 34 pass; `npx vitest run src/seo`: all
  pass; ingest tests (`test_learn_links.py`, `test_legacy_redirect_gate.py`,
  `test_redirect_cleanup.py`): 59 pass; `.agents/sow/audit.sh`: clean. Earlier rounds re-ran the
  same set after each change.
- `npx vitest run src/seo`: all pass. Ingest redirect tests: 43 passed. The full vitest suite has 5
  failures in component snapshot and CSS tests (`Grid_integrations`, `Nedi`) that import no file
  this SOW changed.

Real-use evidence:

- The deploy-preview check above serves the same `netlify.toml` that production deploys.

Reviewer findings:

- cubic: asked for `status = 302`; rejected, the moves are permanent and no rule was described as
  temporary.
- CodeRabbit: section inventories counted distinct suffix strings, so `/x` and `/x/` would pass as
  two routes; fixed by counting normalised full source paths.
- Independent review (P2): the former Zabbix Preprocessing page redirected to the Nagios page, a
  different collector of the same plugin; the Zabbix module no longer exists, so it went to
  `/docs/collecting-metrics` like the other removed collectors (the sixth review moved it to the
  Applications collector index). Same-failure search over the 84 rules
  outside the 302-rule `/docs/agent/` batch: no other target names a different subject (category pages go to their
  parent or, for FTP servers, to ProFTPD, the category's only collector per the ingest that moved it).
- Independent review (P2): `.agents/sow/audit.sh` skipped `.agents/sow/done/` in its default
  sensitive-data scan, so a completed SOW escaped the check; `done/` is now scanned.
- Independent review (P3): skill wording overstated what the wildcard guarantees, and the spec
  rationale below was imprecise; both corrected.
- Independent review, second round (P2): the former Troubleshoot with AI Button page now goes to
  Custom Investigations, which documents that button; the former Netdata Web Client guide now goes
  to Supported AI Clients, which lists it. Both had pointed at broader parents.
- Second round, consequence: the new Custom Investigations target made the existing "active
  wildcard source" mutation test hit the chain check before the shadow check; its fixture now uses
  `/docs/netdata-ai/insights/*`, a rendered section no rule targets, so it still tests shadowing.
- Second round (P2): a test now asserts the destination of both escaped spellings of the auth
  integrations page and its three children, so dropping `:splat` fails the suite.
- Second round (P2): the SOW close happened in a later commit than the implementation; recorded as
  decision 6 above.
- Second round, not changed here: the standalone link-integrity job treats any path under a
  redirect wildcard as existing (`scripts/link-integrity/check.mjs`), so a mistyped link under
  `/docs/snmp-traps/` would pass it; the strict rendered-link gate in the Netlify build still fails
  any rendered link to a wildcard source. This is the existing behavior for every wildcard (Network
  Flows included) and was reported to the user as a separate decision.
- Third round (P2): `/docs/agent/parser` now goes to the libnetdata page, like the existing parser
  aliases; the auth test also asserts that the four decoded destinations render and do not redirect
  again; the `/docs/agent/` counts above are reconciled; the follow-ups below are tracked.
- Third round, rejected: the old HyperV page stays on the Hyper-V collector page (the visitor's
  subject, and the destination master already uses for `/docs/data-collection/windows-systems/hyperv`);
  the old ISC BIND page stayed on Collecting Metrics (Learn has no BIND collector page; the go.d
  plugin page only lists the module with a source link; reversed in the fifth round, below); the Netdata Web Client guide stays on
  Supported AI Clients, whose stale listing is an upstream docs defect.
- Fourth round (P2): the decoded `agent-alert-notifications` alias now goes to the Agent
  Notifications Reference, like the older `alerts-and-notifications` spelling, and an exact rule for
  its `&amp;` spelling sits ahead of the escaped notifications wildcard, which would otherwise have
  sent it through two hops.
- Fifth round (after rebasing on master):
  - Accepted: the old `node.d.plugin/named` page now goes to Netdata's BIND 9 monitoring guide on
    www.netdata.cloud, the target master's hand-maintained BIND 9 alias already uses
    (`static.toml`, `/docs/data-collection/dns-and-dhcp-servers/bind9`). It covers the same server
    in one hop; Collecting Metrics did not.
  - Accepted: the same-site checker reports a same-host destination on a non-default port, and
    `redirectMatches` uses the resolver's matcher.
  - Accepted: the redirect spec and skill state which routes the one-hop guarantee covers, the
    older `/docs/agent/netdata-cloud/*` wildcard, and that `/` is an allowed link target, not a
    rendered route.
  - Rejected: "missing `/docs/agent/.../agent-alert-notifications` aliases". The fourth-round fix
    concerned `/docs/alerts-&-notifications/notifications/agent-alert-notifications` and its `&amp;`
    spelling (both present); the review prompt misnamed the prefix.
  - Fixed by user decision (2026-12-02, "1a"): a renamed page among the pinned routes made ingest
    raise, and the verifier rejected the exact rule that resolves it, because each pinned route had
    to land on `target_prefix + suffix`. The verifier now accepts an exact rule placed before the
    section wildcard as an override when it lands on a rendered page in one hop; the generator
    already skips generated rules whose source has a static exact rule. Applies to Network Flows
    and SNMP Traps; a test covers both the accepted and the rejected override, and the skill
    records the procedure.
  - Shared audit coverage (`.mdx` files, TODO backups, quoted keys, an address with its context on
    the previous line), plus the two earlier exemption findings: by user decision (2026-12-02, "2a")
    tracked in the repository that maintains the shared bootstrap skill, fixed there (commit
    `c2a60c1`), and `.agents/sow/audit.sh` here refreshed from that version.
- Sixth round:
  - Accepted, targets: the old `checks.plugin` page goes to the Daemon Configuration Reference,
    which documents that plugin's `checks` option; Fronius and Stiebel Eltron go to the Hardware and
    Sensors collector index; RetroShare and Zabbix Preprocessing go to the Applications collector
    index (closer parents than Collecting Metrics). Same-pattern search over every batch rule that
    targets `/docs/collecting-metrics` or the Developer and Contributor Corner root: Energi Core
    Wallet stays on Collecting Metrics (no blockchain category exists today); `/docs/collecting` and
    `/docs/agent/collecting-metrics` are the section itself.
  - Accepted, verifier: a pinned-route override is accepted only after the relocated page stops
    rendering; while it renders, an override fails ("override replaces a live page"). The test now
    covers a real rename and that rejection.
  - Accepted, ingest: `ingest/autogenerateRedirects.py` renders `netlify.toml` (and raises on a
    static wildcard conflict) before it appends moved pages to the legacy catalogue, so an ingest
    stopped by that conflict leaves both files unchanged (an I/O error on the final write is
    tracked in SOW-0004); a test drives `main` through the conflict. The skill
    separates catalogue-tracked renames (ingest stops) from untracked pinned routes (the build
    fails).
  - Accepted, same-site checker: a redirect port is judged against the destination's own scheme;
    the hop that leaves the site counts toward the 10-hop limit.
  - Accepted, records: the spec states the hop limit, that leaving Learn ends the check, and two
    pre-existing verifier gaps (absolute Learn destinations, trailing-slash spellings in the
    rendered-link gate); SOW-0003 records its spec; the preview record below covers the final rules.
- PR bots after the sixth round: the graph verifier now rejects an absolute Learn URL as a target
  (it would have skipped the rendered-target check); the skill checklist accepts published files
  for asset aliases and names the `/` link exception. Rejected: pinning each renamed-page override
  target in the policy. The verifier cannot judge the subject of any exact rule; the override is a
  reviewed rule like every other, and a policy pin would record the same decision twice. Shared
  audit placeholder names: reported to the user for the shared skill.
- Seventh round:
  - Accepted, targets: the former parser guide (streaming and plugin input) goes to External
    Plugins, which documents the protocol it parses; the spawn server alias goes to libnetdata,
    where the spawn server now lives; the eBPF test README (the synchronization tester) goes to
    the eBPF Sync collector page.
  - Accepted, gates: the graph verifier rejects a protocol-relative target, an absolute target on
    `learn.netdata.cloud.` (root dot) as well as the plain host, and a source that encodes `:` or
    `*` (the checkers decode sources, which would turn it into pattern syntax). The same-site
    checker treats a root-dotted host as the same host and rejects such sources too. No current
    rule uses any of these forms.
  - Accepted, records: this SOW's superseded audit statements and the ingest claim are corrected;
    `AGENTS.md` states that the `src/seo` tests need a build; the spec records the external-target
    wildcard gap below as pre-existing.
  - Shared audit coverage (`.mjs` in the changed-file mode, `.mdx` in the default mode, a quoted
    YAML `community` key): the file is the shared skill's audit; reported to the user for that
    repository, as before.
- Eighth round:
  - Accepted, ingest: `ingest/learn_links.py` accepted any link that matched a wildcard source, so
    a mistyped child of the new SNMP Traps wildcard would have passed the ingest broken-link
    report. It now follows the first matching wildcard's `:splat` destination and reports the link
    when that page does not exist. A test covers it; on the current docs the report is unchanged
    (0 broken links before and after).
  - Accepted, same-site checker: `#top` (any case) is accepted on any page, as browsers scroll to
    the top when no element has that id.
  - Accepted, verifier: two spellings of one source (`%64ocker` and `docker`) are now one identity
    and fail as a duplicate.
  - Rejected, Scheduler target: the shared scripts.d scheduler no longer exists; scheduling is
    collector-local in the Nagios collector, the plugin's only collector (netdata/netdata @
    3f7e5eb3d5, `src/go/plugin/scripts.d/README.md:3-5`). The Nagios page documents that
    scheduling, so it is the successor, not a sibling.
  - Recorded, not changed: two relocated SNMP Traps headings were renamed by the owning source, so
    their old fragments open at the page top (spec, Known gaps); the root-dotted host limit of the
    rendered-link gate is in the spec too. Corrected the Zabbix record above.
  - Shared audit coverage again: tracked by user decision "A" (see Followup).
- Ninth round:
  - Accepted, verifier: decoding sources only for duplicate detection left matching and shadow
    checks on the raw spelling (`/docs/snmp-traps/%71uick-start` below the SNMP wildcard would
    have passed). A source may now escape only characters that cannot appear raw (every current
    escaped source uses `%20` only), so each path has one spelling and the raw checks are exact;
    this replaces the narrower `%3A`/`%2A` check.
  - Accepted, ingest: a link reaching a page through a wildcard now has its anchor checked on the
    landing page (`/docs/snmp-traps/trap-profiles#profile-reload-behavior` is reported). On the
    current docs the report is still empty.
  - Accepted, both link checks: a `:~:` text directive after an element id is ignored, and the id
    is checked.
  - Accepted, records: the spec and skill state the wildcard policy for new rules and name the
    legacy `/docs/agent/netdata-cloud/*` exception.
  - Shared audit coverage: by user decision (2026-12-02, "A") tracked in the shared skill's
    repository (see Followup).
- PR bots after the ninth round: the ingest report decodes a wildcard's captured remainder once
  (a link escaping `%25` no longer lands on another page) and checks fixed wildcard destinations
  too; the graph verifier compares sources decoded per segment, as the same-site checker does, and
  reports an incomplete UTF-8 escape with its line; the spec states that `#top` falls back to the
  page top only when no element has that id.
- Tenth round, and user decisions (2026-12-02, "1A 2A 3B 4A"):
  - 1A, ingest: the wildcard resolution added to `ingest/learn_links.py` in the eighth and ninth
    rounds had its own false results (`#top`, an encoded `/`, a fragment behind two redirects).
    Reverted to master; the gap is recorded in the spec. The required same-site job resolves these
    links correctly and blocks merging, so the ingest report loses only an early warning.
  - 2A, checkers: the element id now ends at a literal `:~:` before decoding, for link and redirect
    fragments alike, and the old decoded-prefix exemption is removed (an encoded `%3A~%3A` no
    longer skips the anchor check; this predates the PR). A source escape must use uppercase hex,
    so `%c3` and `%C3` cannot be two spellings. Tests cover both.
  - 3B, Go helper packages: `pkg`, `pkg/matcher`, `pkg/iprange` and `pkg/stm` stay on the go.d.plugin
    page. Their own references exist only on GitHub; the go.d.plugin collector guide links the
    helper-packages guide, and no rule sends Learn readers to GitHub.
  - Accepted, records: the skill's rename runbook covers a moved upstream file; the spec names both
    kinds of `/docs/agent/` rule; the CI summary shows where a broken redirected link lands.
  - 4A: one final review round; if it reports only checker edge cases, they are recorded and the
    review cycle stops.
- Eleventh (final) round, closed under decision 4A:
  - Accepted, target: the RetroShare alias goes to the netdata.cloud RetroShare guide, which covers
    the old page's metrics (bandwidth, peers, DHT) and says how to collect them now that the
    collector is gone (read 2026-12-02), as the BIND alias does. Energi Core Wallet stays on
    Collecting Metrics: its netdata.cloud guide still describes the removed collector's charts.
  - Accepted, runbook: when an upstream file and its slug both move, ingest pairs moves by GitHub
    source and generates no redirect for the page's previous address under the new prefix; the
    skill now requires an exact rule for that address too.
  - Accepted, records: SOW-0003 states the advisory jobs' remaining dependency on
    `redirect_sources` and the root-dot host classification change.
  - Recorded, not changed (checker edge case, decision 4A): the graph verifier's encoded-spelling
    comparison with rendered files is a known gap in the spec.
  - Recorded, not changed: the netdata.cloud BIND guide links its setup instructions to
    `/docs/agent/collectors/go.d.plugin/modules/bind/`, which an existing rule sends to Collecting
    Metrics; the link belongs to the website repository.
  - Shared audit: fixed in the shared skill (ai-installer `c9fe415`, its SOW-0166);
    `.agents/sow/audit.sh` here is refreshed from it. Default scan: clean. The optional modes find
    nothing in this SOW's artifacts: the changed-file mode reports only third-party files in the
    untracked, locally installed `scripts/site-build-gate/node_modules`, and the full-history mode
    reports example addresses in published, ingested docs.
  - The review cycle stops here (decision 4A).
- PR bots after the tenth round: a raw non-ASCII source is rejected (it must be percent-encoded),
  so a non-ASCII path has one spelling too; a test locks in that a missing id before a `:~:` text
  directive is reported; the spec names the link checker as the actor.
- PR bots after the seventh round: a target starting with `/\` (which browsers read as
  protocol-relative) and any backslash in a target are now rejected, with tests; the encoded `*`
  source case is tested. A quoted password containing `,` or `&` in the shared audit: reported to
  the user for the shared skill, with the other audit gaps.
- PR bots (CodeRabbit, cubic) on the later commits: section-inventory normalization now has a
  regression test; the same-site resolver matches parameter rules with either trailing slash and
  resolves dot segments, protocol-relative hosts and named `:splat` parameters in rules; the redirects skill states where a batch must go relative
  to earlier wildcards, the `&amp;` decoding wildcards, the `:splat` limit of the chain check, and
  what to do when a generated rule's target differs; `AGENTS.md` states that pytest is installed
  separately; a redirect contract spec was added (see the artifact maintenance gate); SOW-0001
  records the heading changes consistently; SOW-0004 uses a valid gate status.
- Fourth round, outside this SOW: other children of the escaped notifications wildcard already
  reach two hops on master (for example `configure-health-alerts`); recorded in SOW-0004.
- Second round, not changed here: the audit script, copied unchanged apart from the scan list from
  the bootstrap skill, can report a clean verdict when a scan cannot read a file, when a runtime
  skill lacks `SKILL.md`, and counts the template's empty Regression Log heading; reported to the
  user for the shared skill. The template is now included in the sensitive-data scan.
- Independent review, outside this SOW: the rendered-link checker compares exact redirect sources
  without trailing-slash normalisation (pre-existing on master); reported to the user, not changed.

Same-failure search:

- Other `&amp;` rules: the notifications wildcard has no child with a second escaped segment; no rule
  target contains `&amp;`.
- Other relocated sections: Network Flows already pinned; SNMP Traps was the only section moved
  without child redirects among the requested addresses.

Sensitive data gate:

- The changed files hold URL paths, aggregate counts and policy text only.

Artifact maintenance gate:

- AGENTS.md: Project Skills Index updated.
- Runtime project skills: `project-redirects` added.
- Specs: added `.agents/sow/specs/redirects.md`, the public redirect contract (where rules live, the
  one-hop and rendered-target guarantees, wildcard policy, and which gates enforce them during
  `npm run build:netlify` and in the same-site job). The individual rules stay in `static.toml` and
  `config/redirect-policy.json`.
- End-user/operator docs: unaffected; no published page changes.
- End-user/operator skills: none exist.
- SOW lifecycle: completed in `done/` in the pull request that carries the work.

Specs update:

- `.agents/sow/specs/redirects.md` added; see the artifact maintenance gate above.

Project skills update:

- `project-redirects` records the workflow, the wildcard measurement, file mirroring and the preview
  check.

End-user/operator docs update:

- None, as above.

End-user/operator skills update:

- None exist.

Lessons:

- Measure what a wildcard would catch before adding it.
- Assistants request real former pages far more than guessed ones; repository history separates them.

Follow-up mapping:

- 165 guessed URLs: rejected for this batch by user decision 1; a later batch needs its own SOW.
- Reply to the SEO team: communication outside the repository, not repository work.
- Wildcard destinations unchecked by the required same-site job: fixed in this pull request by
  SOW-0003 (user decision, 2026-12-01). Wildcard aliases that become chains after a later rename:
  tracked in `.agents/sow/pending/SOW-0004-20261201-wildcard-alias-chains.md`.
- Audit script weaknesses (unreadable files counted as clean, missing runtime `SKILL.md` not failing
  the verdict, the template's Regression Log heading counted as a regression, nested `AGENTS.md`
  not content-scanned): rejected for this repository, because `.agents/sow/audit.sh` is the shared
  bootstrap skill's audit; by user decision (2026-12-01) it was fixed in the repository that
  maintains that skill (its SOW-0164, commit `146e45c`), and `.agents/sow/audit.sh` here was
  refreshed from that version (it now fails closed without Perl, counts missing runtime `SKILL.md`
  files in the verdict, and matches only dated regression headings). Two later PR-bot findings (a line
  containing both a bearer credential and the word `token` was exempted; an email address was
  exempted when any example domain appeared on its line) are superseded: the shared skill fixed
  them (its SOW-0165, commit `c2a60c1`) and this copy was refreshed from it.
- Supported AI Clients still lists the retired Netdata Web Client: rejected here, because the page
  is generated from netdata/netdata docs; by user decision (2026-12-01) it is fixed by
  netdata/netdata#25108.

## Outcome

Dead Learn URLs with backlinks or recurring requests now land on their current page in one hop.

## Lessons Extracted

- Captured in `.agents/skills/project-redirects/SKILL.md`.

## Followup

- SOW-0004 (pending): wildcard aliases that land on another rule's source.
- Shared audit coverage gaps (`.mjs` in the changed-file mode, `.mdx` under specs and skills in the
  default mode, a quoted `community` key, identifier-style placeholders reported as bearer tokens,
  a quoted password containing `,` or `&`): by user decision (2026-12-02, "A") tracked as SOW-0166
  in the repository that maintains the shared bootstrap-sow skill; fixed there (commit `c9fe415`)
  and `.agents/sow/audit.sh` here refreshed from it.
