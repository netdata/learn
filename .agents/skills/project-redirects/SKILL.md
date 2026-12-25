---
name: project-redirects
description: "Mandatory workflow when adding, changing or removing Netlify redirect rules for learn.netdata.cloud (static.toml, the static section of netlify.toml, config/redirect-policy.json, scripts/verify-redirect-graph.js). Use before choosing redirect targets, adding a wildcard, or claiming a redirect batch is validated."
---
# Learn Redirects

## Purpose

Keeps redirect batches correct: every exact same-site rule and every pinned historical route lands
on a rendered page or published file in one hop (rules to other hosts are only checked as valid
URLs; other wildcard children are not guaranteed, see SOW-0004), new wildcards stay
bounded to relocated sections whose whole historical inventory is pinned and verified (the legacy
`/docs/agent/netdata-cloud/*` wildcard predates this rule), and the two
redirect files stay in sync. Beyond the pinned inventory, a section wildcard also aliases every
page added later under the new prefix, and forwards unknown children to the new prefix, where they
still answer 404.

## Scope

Use this skill when:

- adding redirects for dead URLs (backlinks, crawler or assistant requests, moved sections);
- relocating a docs section whose old paths must keep working;
- editing `config/redirect-policy.json` or `scripts/verify-redirect-graph.js`.

Do not use this skill for:

- the generated dynamic section of `netlify.toml` (written by `ingest/autogenerateRedirects.py`
  during ingest; fix its producer, not the output);
- redirects on www.netdata.cloud (the website repository).

## Mandatory Knowledge

- Hand-maintained rules live in `static.toml`. The static section of `netlify.toml` (between
  `# section: static << START` and `# section: static << END`) must be identical to it; edit both.
- Netlify applies the first matching rule. A wildcard placed before an exact rule it matches makes
  that rule dead, and the verifier fails with "shadowed by wildcard".
- When a static wildcard whose destination ends in `:splat` covers a generated rule and the
  wildcard's expanded target equals the generated target, the ingest generator drops the generated
  rule; if the targets differ it raises an error (`ingest/autogenerateRedirects.py`,
  `write_netlify_config`). When the targets match, remove the covered generated rule from
  `netlify.toml` yourself until the next ingest (or regenerate with the script's `--refresh-current`
  path), or the verifier reports the shadowing (SOW-0002). When they differ, decide the intended
  destination first and change the wildcard or add an exact exception ahead of it; removing the
  generated rule alone silently changes where that page goes.
- The verifier rejects exact-rule chains, targets that do not render, sources that shadow rendered routes, and
  returned retired wildcards (`retired_wildcard_sources`). Relocated sections (`network_flows`,
  `snmp_traps`) pin their full pre-move inventory in the policy. For `:splat` wildcards it probes the
  pinned routes and one synthetic suffix only, so it can miss another child that lands on another
  rule's source (a two-hop chain); check those overlaps by hand (SOW-0004). A wildcard with a fixed
  destination is checked like an exact rule.
- Renames under a relocated section, two cases:
  - A route the legacy catalogue tracks (`LegacyLearnCorrelateLinksWithGHURLs.json`, such as SNMP
    Trap Profile Format) whose GitHub source file still exists: ingest stops with "Static wildcard
    conflicts" before it changes the catalogue or `netlify.toml`. If the source file moved too,
    the catalogue entry no longer resolves, ingest succeeds, and the build verifier fails as below.
    Ingest pairs moves by GitHub source, so it then generates no redirect for the page's previous
    address under the new prefix either: add an exact rule for that address too, and check both the
    historical and the previous address answer one 301 to the renamed page.
  - A pinned route the catalogue does not track (such as SNMP Traps Quick Start): ingest succeeds
    and the build verifier fails ("Historical ... route is not terminal").
  In both, add an exact rule from the old address to the renamed page above the section wildcard,
  in both files. The verifier accepts it only when the relocated page no longer renders and the
  rule lands on a rendered page in one hop; ingest skips its generated rule for that source.
- Rendered pages must not link to a redirect source; the one allowed exception is `/`
  (`allowed_rendered_redirect_sources` in `config/redirect-policy.json`), which is not a rendered
  page itself and redirects to Ask Nedi.
- The live sitemap writes `&` as `&amp;`; decode it before comparing routes. Paths with a literal
  `&amp;` are real requests from sites that publish escaped links.
- The repository builds with Node.js 26 and Yarn 1; the gate package accepts only the Node.js
  majors in its `engines` field (22 and 26 since 10.2.0).

## Best Practices

- Prefer exact rules. A wildcard is right for a whole relocated section where every old child has a
  new counterpart (the Network Flows and SNMP Traps moves), or for decoding a literal `&amp;`
  segment across a section (the notifications and authentication wildcards).
- Before adding a wildcard, measure what it would catch: in SOW-0002 a `/docs/agent/*` rule would
  have turned about 1,550 requested dead paths into 301s ending on a 404.
- Use the history of this repository to decide whether a path was a real page (`git log` on
  `docs/`, slug and `learn_link` frontmatter, earlier rules). Real former pages and URLs with live
  backlinks get rules; guessed URLs need an explicit user decision.
- Target the page that covers the same subject today; when none does, the closest parent section.
  A 301 followed by a 200 does not prove the subject matches: read the old page (from git history)
  and the target before choosing. A removed collector whose module no longer exists goes to
  a current Netdata guide on the same subject when one exists and is accurate (www.netdata.cloud
  Monitoring 101, as for BIND and RetroShare; read it first, some still describe removed
  collectors), else to the current collector category index for its subject (for example Hardware and Sensors,
  Applications), or `/docs/collecting-metrics` when no category fits; never to a sibling collector
  of the same plugin (SOW-0002: Zabbix). A removed shared component that upstream folded into one
  collector goes to that collector (SOW-0002: the scripts.d Scheduler to Nagios). A removed feature that a reference page still documents
  goes to that reference (SOW-0002: `checks.plugin` to the Daemon Configuration Reference).
- Add a batch under a dated comment that says what the batch is and how targets were chosen. Netlify
  uses the first match, so any rule whose source an earlier wildcard also matches must go above that
  wildcard (as SOW-0002 did for the `&amp;` exceptions); the rest can go at the end of the static
  section.

## Bad Practices

- Catch-all wildcards over legacy prefixes: they hide 404s behind redirects that still end on a 404.
- Editing only one of `static.toml` / `netlify.toml`.
- Rewriting `config/redirect-policy.json` with a JSON dumper: it reformats unrelated arrays; insert
  text instead.

## Workflow Checklist

1. Collect the dead URLs and their evidence (backlinks, request counts, repository history).
2. Check each URL live (`curl -s -o /dev/null -w '%{http_code} %{redirect_url}'`) and against the
   existing rules; drop those already handled.
3. Choose each target; confirm it is a rendered route, or a published file for an asset alias such
   as the favicon, and not itself a redirect source. Write same-site targets as paths.
4. Write the rules to `static.toml` and mirror the static section into `netlify.toml`.
5. For a relocated section, add its inventory to the policy and its tests.

## Validation Checklist

Before claiming done:

- `npm run build:netlify` with Node.js 26: the redirect graph, rendered-link and site gates pass.
- The required same-site job follows redirects to their final page (SOW-0003): run
  `node scripts/link-integrity/check.mjs inventory --build-dir build --redirects netlify.toml
  --policy config/link-integrity.json --output <file>` and then `... same-site --inventory <file>`
  on the build; `node --test tests/link_integrity.test.mjs` covers the checker.
- `npx vitest run src/seo` and the ingest redirect tests (`pytest` in `ingest/`) pass; update the
  pinned wildcard list in `src/seo/renderedLinks.test.js` when adding a wildcard.
- On the pull request's deploy preview, every new source answers 301 to its target and ends on 200
  after one hop.
- `src/seo/redirectGraph.test.js` reads `build/`, so keep it until the tests have run. Removing it
  afterwards is optional disk cleanup, not part of validation.

## Evidence

- `scripts/verify-redirect-graph.js`: the redirect gates.
- `ingest/autogenerateRedirects.py` (`write_netlify_config`): static wildcard subsumption.
- `SOW-0002`: the fifth redirect batch, the wildcard measurement and the preview check.

## Update Rules

Update this skill when:

- a gate, generator or test changes how redirects are validated;
- a batch finds a new failure mode (encoding, ordering, shadowing);
- the user changes which URL classes get redirects.
