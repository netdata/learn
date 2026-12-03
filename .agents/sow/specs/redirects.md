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

- Every exact same-site rule, and every pinned historical route of a relocated section, ends on a
  rendered page or a published file (such as the favicon image) in one hop (same-site targets are
  written as paths; an absolute Learn URL, any protocol-relative target (including one that starts
  with `/\`) and a backslash in a target are rejected; a source has one spelling: escaping a
  character that may appear raw, such as `%71` for `q` or `%3A` for `:`, lowercase hex in an escape,
  and a raw non-ASCII character are rejected): no chains, no cycles, no
  target that is itself a redirect source or that does not render. Other children of a wildcard are
  not guaranteed: they may land on a 404 or take a second hop (Known gaps). Rules to other hosts are
  only checked to be valid URLs.
- No rule's source is a rendered page; `/` is not rendered and redirects to Ask Nedi.
- All rules are permanent (301). None is a rewrite (200) or forced.
- A relocated section keeps every address it had before the move: Network Flows (42 routes) and
  SNMP Traps (18 routes) are pinned in the policy and each must reach its new page in one hop.
- New wildcards are added only for relocated sections and for decoding a literal `&amp;` segment
  across a section (the legacy `/docs/agent/netdata-cloud/*` wildcard below predates this policy). A section wildcard also aliases pages added later under the new prefix, and sends unknown
  children to the new prefix, where they answer 404 as before.
- Under the legacy `/docs/agent/` prefix, new rules are exact: prefix aliases to the same path
  under `/docs/` when that page exists, and hand-chosen targets for former pages whose subject moved;
  unmatched addresses answer 404. The older `/docs/agent/netdata-cloud/*` wildcard is the
  one exception and sends every child to Spaces and Rooms.
- Rendered pages do not link to a redirect source, except to `/`, which the policy allows as a link
  target (`allowed_rendered_redirect_sources`).
- A same-site link in the rendered site must reach a rendered page and fragment (or `#top`, which
  browsers treat as the top of a page that has no element with that id; the link checker
  ignores a `:~:` text directive after the id when it checks the fragment) after
  following redirects, within 10 hops; a redirect that leaves Learn ends the check (the hop that leaves
  counts toward the limit).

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
  automatically: SOW-0004. The escaped notifications wildcard already has such children on master.
- The ingest broken-link report (`ingest/learn_links.py`) accepts any link that matches a wildcard
  source without checking where it lands (by user decision, 2026-12-02, "1A"); the required
  same-site job follows the redirect and reports a missing page or fragment.
- The graph verifier compares a source with rendered files and other rules in its encoded
  spelling (`%C3%A9`), while the same-site job decodes it; a source that escapes a character in a
  rendered path could shadow that page unnoticed. Current sources escape only spaces, and no
  rendered path contains one.
- A wildcard whose target is another host is not registered for shadowing checks, so an exact rule
  after it would be shadowed silently (pre-existing; every current wildcard targets a path).
- The rendered-link gate compares a link to exact redirect sources as spelled, so a link that adds
  a trailing slash to a redirect source, or names the host as `learn.netdata.cloud.`, is not caught
  there; the same-site job resolves both.
- Old fragments on a redirected page survive only when the owning source keeps the heading: the
  relocated SNMP Traps pages renamed two headings (`#sources-and-attribution`,
  `#profile-reload-behavior`), so those deep links open at the top of the right page.
