# Redirects on learn.netdata.cloud

What visitors, crawlers and AI assistants can rely on when they request an address that is not a
current page.

## Where the rules live

- Hand-maintained rules: `static.toml`. The static section of `netlify.toml` is an identical copy.
- Generated rules: the dynamic section of `netlify.toml`, written by
  `ingest/autogenerateRedirects.py` when ingest moves or renames a page.
- Policy: `config/redirect-policy.json` (pinned historical inventories of relocated sections,
  retired wildcard sources, required exact redirects).
- Netlify applies the first rule that matches, and a file that exists is served before any rule.

## Guarantees

- Every same-site rule ends on a rendered page in one hop: no chains, no cycles, no target that is
  itself a redirect source or that does not render. Rules to other hosts are only checked to be
  valid URLs.
- No rule's source is a rendered page, except `/`, which the policy allows
  (`allowed_rendered_redirect_sources`).
- All rules are permanent (301). None is a rewrite (200) or forced.
- A relocated section keeps every address it had before the move: Network Flows (42 routes) and
  SNMP Traps (18 routes) are pinned in the policy and each must reach its new page in one hop.
- Wildcards exist only for relocated sections and for decoding a literal `&amp;` segment across a
  section. A section wildcard also aliases pages added later under the new prefix, and sends unknown
  children to the new prefix, where they answer 404 as before.
- Legacy prefixes such as `/docs/agent/` have exact rules only, for addresses whose page exists
  under `/docs/`; other addresses under them answer 404.
- Rendered pages do not link to a redirect source, except the policy-owned `/` entrypoint.
- A same-site link in the rendered site must reach a rendered page and fragment after following
  redirects.

## Enforcement

- `npm run build:netlify` runs `scripts/verify-redirect-graph.js` (rules, chains, rendered targets,
  pinned inventories) in every mode, and `scripts/verify-rendered-links.js` (no rendered link to a
  redirect source) when the generated-output marker exists, as it does on master
  (`scripts/run-post-build-gates.mjs`).
- The required GitHub job "Required same-site links" (`scripts/link-integrity/check.mjs same-site`)
  follows redirects for every rendered same-site link.
- `src/seo/redirectGraph.test.js`, `src/seo/renderedLinks.test.js` and
  `tests/link_integrity.test.mjs` cover the gates.

## Known gaps

- A `:splat` wildcard child that lands on another rule's source (a two-hop chain) is not detected
  automatically: SOW-0004.
