# Netdata Learn Working Rules

## Goals

This repository builds `learn.netdata.cloud` with Docusaurus and deploys the static result through
Netlify. Public-route validation must use rendered output; source Markdown alone is not proof that
a published path or fragment exists.

## SOW System

This project uses a local Statement of Work system.

The SOW system is self-contained in this repository. Normal SOW work must not depend on `~/.agents`, `~/.AGENTS.md`, global skills, global templates, or global scripts. Use this `AGENTS.md`, project-local SOW files, project-local specs, project-local skills, and the active SOW.

### Roles

- **User responsibilities:** purpose, scope decisions, design forks, risk acceptance, destructive approvals, and final product judgment.
- **Assistant responsibilities:** investigation, evidence, implementation, tests or equivalent validation, reviews, documentation, memory updates, and concise reporting.

### Required First Checks

Before creating a SOW or starting non-trivial implementation:

1. Confirm the user has requested implementation.
2. Inspect code/docs/data to establish whether a change is needed.
3. Read pending/current SOWs for overlap, contradictions, and existing decisions.
4. Read relevant specs under `.agents/sow/specs/`.
5. Inspect `.agents/skills/project-*/SKILL.md` and load every runtime project skill whose trigger matches the work.
6. Ask the user only for irreducible product/design/risk decisions.

### Git Worktrees

Assistants must not create git worktrees on their own. Create a git worktree only when the user explicitly asks for it or approves it.

### Sensitive Data In Durable Artifacts

SOWs, specs, documentation, project skills, agent instructions, and code comments are commit-ready artifacts. Treat them as public unless a repository-specific policy explicitly says otherwise.

CRITICAL: Never write raw sensitive data to durable artifacts. This includes passwords, API keys, bearer tokens, SNMP communities, private keys, connection strings with embedded credentials, session cookies, community member names, customer names, customer identifiers, personal data, non-private IP addresses that can identify customers, private endpoints, account IDs, and proprietary incident details.

Write only sanitized evidence:

- use placeholders such as `[REDACTED_SECRET]`, `[CUSTOMER]`, `[ACCOUNT]`, `[PRIVATE_ENDPOINT]`;
- use stable aliases such as `customer-a` only when the real mapping is not stored in the repository;
- cite file paths, line numbers, command names, schema fields, or error classes instead of copying sensitive values;
- summarize logs and traces; include only minimal redacted snippets.

If sensitive data is required to continue, stop and ask the user for a secure handling path. If sensitive data is found in a durable artifact, sanitize it before any commit. If sensitive data was already committed, tell the user and do not rewrite history without explicit approval.

### Open-Source Reference Evidence

When a SOW uses external open-source repositories as evidence, record the upstream repository identity and checked commit, not the workstation mirror path.

For local mirrored or cloned open-source repositories, cite evidence in this form:

```text
owner/repo @ commit
relative/path/inside/repo:line
```

Rules:

- Never use workstation absolute paths for external open-source evidence in SOWs.
- Resolve `owner/repo` from the repository remote, not only from the local directory name.
- Record the commit with `git -C <repo> rev-parse --short=12 HEAD` or the full hash when precision matters.
- Use paths relative to the upstream repository root after the `owner/repo @ commit` line.
- If multiple repositories were checked, list each repository and commit separately.

### Pre-Implementation Gate

Implementation covered by a SOW must not begin until the SOW contains a concrete `## Pre-Implementation Gate` section. Before moving a SOW from `pending/open` to `current/in-progress`, or before continuing implementation in an existing current SOW that lacks this section, fill the gate.

The gate must record:

- Problem / root-cause model: what is happening, why it is happening, and what evidence supports that model.
- Evidence reviewed: specs, code, docs, tests, logs, traces, prior SOWs, issues, or external references checked. Open-source references from local mirrors or clones must be cited as `owner/repo @ commit` plus repository-relative paths, never as workstation absolute paths.
- Affected contracts and surfaces: APIs, schemas, files, commands, UI, docs, specs, skills, tests, integrations, operators, users.
- Existing patterns to reuse: local modules, helpers, conventions, tests, and docs that should shape the implementation.
- Risk and blast radius: regressions, compatibility, performance, security, data loss, migration, rollout, and operational risks.
- Sensitive data handling plan: whether the work may expose secrets, credentials, bearer tokens, SNMP communities, community/customer data, personal data, non-private customer-identifying IPs, private endpoints, or proprietary incident details; how evidence will be redacted in SOWs, specs, docs, skills, instructions, and code comments.
- Implementation plan: ordered chunks with scope, dependencies, and files or modules likely to change.
- Validation plan: tests, fixtures, manual checks, real-use evidence, review passes, and same-failure searches.
- Artifact impact plan: expected updates to `AGENTS.md`, runtime project skills, specs, end-user/operator docs, end-user/operator skills, and SOW lifecycle.
- Open decisions: resolved decisions or numbered options for the user; unresolved decisions block implementation.

Generic placeholders such as `TBD`, `N/A`, or "to be checked later" are invalid unless the SOW explains why the item truly does not apply. If the gate exposes an unknown that cannot be resolved by investigation, stop and ask the user before implementation.

### When A SOW Is Required

Create or reuse a SOW only after the user requests implementation and preliminary analysis confirms a non-trivial change is needed.

Questions, discussions, reviews, status reports, and read-only investigation do not need a SOW. Trivial implementation such as typo or formatting-only fixes does not need one.

When unsure whether a change is needed, investigate first. When an authorized change has unclear risk, treat it as non-trivial.

### SOW Locations

- Pending: `.agents/sow/pending/`
- Current: `.agents/sow/current/`
- Done: `.agents/sow/done/`
- Specs: `.agents/sow/specs/`
- Template for new SOWs: `.agents/sow/SOW.template.md`
- Local audit: `.agents/sow/audit.sh`

Create new SOW files from `.agents/sow/SOW.template.md`. The template is project-local and may be customized for this repository.

Empty SOW directories must contain `.gitkeep` or `.keep` so the committed repository preserves the full SOW layout after clone/checkout.

Filename:

```text
SOW-NNNN-YYYYMMDD-{slug}.md
```

Status and directory must agree:

- `open` lives in `pending/`
- `in-progress` lives in `current/`
- `paused` lives in `current/`
- `completed` lives in `done/`
- `closed` lives in `done/`

### SOW Completion And Commit

The successful terminal SOW status is `completed`. `done` is a directory name, not a status value. Never write `Status: done` or `Status: complete`.

When a SOW's work is ready to close:

1. Finish implementation, docs, specs, skills, validation, and follow-up mapping.
2. Update the SOW to `Status: completed`.
3. Move the SOW file to `.agents/sow/done/`.
4. Commit the work, artifact updates, SOW status change, and SOW move together as one commit, unless the user explicitly requested a different commit split.

Do not create a separate commit just to mark or move the SOW. Do not claim a SOW is completed while the implementation and the SOW lifecycle change live in separate uncommitted or separately committed states.

### One SOW At A Time

Never execute multiple SOWs as one batch.

If work overlaps:

- merge or consolidate before implementation; or
- split into separate SOWs and complete one before starting the next.

Progress reports are not stop points. Once a SOW is in progress, continue until it is delivered, failed with evidence, blocked on a real user decision/approval, or superseded by newer user instructions.

### User Decisions

When user decisions are needed:

1. Present concrete evidence with files/lines or source references.
2. Provide numbered options.
3. Explain pros, cons, implications, and risks.
4. Recommend one option with reasoning.
5. Record the user's decision in the SOW before implementation.

### Followup Discipline

"Deferred" is not a terminal outcome.

Before a SOW can close, every valid deferred item must be:

- implemented in the current SOW; or
- explicitly rejected as not worth doing, with evidence; or
- represented by a real pending/current SOW file.

Pre-close, search the SOW for:

```text
defer|later|follow-up|future|TODO|pending
```

Map every remaining item to implemented, rejected, or tracked.

### Regressions

A regression is discovered after a SOW was considered completed or closed, later testing or use finds broken behavior, and the original SOW's claimed outcome is no longer true.

When behavior that a completed SOW claimed working stops working:

1. Find the original SOW in `done/`.
2. Move it back to `current/`.
3. Mark it `in-progress` with a regression note in `## Status`.
4. Append a new dated `## Regression - YYYY-MM-DD` section at the end of the file, after the original outcome, lessons, and follow-up content.
5. In that appended section, record what broke, evidence, why previous validation missed it, the repair plan, validation, and updates needed to specs, skills, docs, audits, or follow-up SOWs.
6. Fix and validate there.

Never prepend regression content above the original SOW narrative. The original requirements, analysis, plan, validation, outcome, lessons, and follow-up must remain readable first.
Do not create a new SOW for a true regression.

### Validation Gate

A SOW cannot be completed until Validation records:

- acceptance criteria evidence;
- tests or equivalent validation;
- real-use evidence when a runnable path exists;
- reviewer findings and how they were handled;
- same-failure search results;
- sensitive data gate: durable artifacts contain no raw secrets, credentials, bearer tokens, SNMP communities, community member names, customer names, personal data, non-private customer-identifying IPs, private endpoints, or proprietary incident details;
- artifact maintenance gate for `AGENTS.md`, runtime project skills, specs, end-user/operator docs, end-user/operator skills, and SOW lifecycle;
- SOW status/directory consistency;
- spec update or specific reason no spec update was needed;
- project skill update or specific reason no skill update was needed;
- end-user/operator docs update or evidence-backed reason none were affected;
- end-user/operator skill update or evidence-backed reason none were affected by docs/spec changes;
- lessons extracted or specific reason there were none;
- follow-up mapping.

Generic "N/A" is invalid.

### Artifact Maintenance Gate

Every SOW close must explicitly record whether each durable artifact class was updated or why no update was needed:

- `AGENTS.md` - workflow, responsibility, local framework, project-wide guardrails.
- Runtime project skills - `.agents/skills/project-*/SKILL.md` for HOW to work here.
- Specs - `.agents/sow/specs/` for WHAT the project does.
- End-user/operator docs - README, docs site, runbooks, published guides, help text, or other human-facing documentation.
- End-user/operator skills - output/reference skills copied or consumed outside normal repo work.
- SOW lifecycle - split, merge, status, directory, deferred work, regression reopening, and follow-up mapping.

This is an assistant responsibility. If a SOW changes behavior, docs, specs, commands, schemas, defaults, workflows, examples, or operating procedure, the assistant must update every affected artifact in the same SOW, or record the evidence-backed reason an artifact is unaffected.

### Specs

Specs are memory of WHAT this project does.

Update specs when shipped work changes:

- product behavior;
- public contracts;
- data formats;
- UX rules;
- business logic;
- operational guarantees;
- known edge cases.

Specs describe current reality, not aspiration. If specs and code disagree, record the discrepancy in the active SOW and resolve or track it.

### Project Skills

Project skills are memory of HOW to work here.

Runtime input project skills should live under `.agents/skills/project-*/SKILL.md`. The `project-` prefix is the generic hook meaning "agents working in this repo must consider this skill." Before non-trivial implementation, inspect those skill descriptions and load every matching runtime skill. Skill descriptions are mandatory hooks, not suggestions.

Do not create generic `project-*` skills only to make the framework look complete. If this project intentionally grows project skills incrementally, record that in the active SOW and keep this section honest until concrete reusable knowledge exists.

Output/reference skills may also use `project-*` when that name is part of the exported artifact semantics. Do not rename, shorten, or change their frontmatter descriptions only to satisfy runtime discovery. Instead, list them separately below and exclude them from default runtime guidance unless editing or validating those artifacts.

Non-`project-*` skills under `.agents/skills/` are not automatically runtime instructions. If they are runtime input skills, rename them or add `project-*` wrappers. If the user explicitly defers conversion, preserve them under `Legacy runtime skills` below and track the unresolved alignment with a real SOW. If they are output/reference skills for end users, operators, or downstream assistants, list them separately below with their intended consumer.

Output/reference skills are part of the documentation/specification surface, not just internal agent memory. When docs, specs, schemas, commands, defaults, examples, or public/operator-facing workflows change, update every affected output/reference skill in the same SOW, or record the evidence-backed reason none are affected.

Skills must be updated during retrospection when:

- the user corrects the assistant's workflow;
- a reviewer finds a repeated mistake;
- validation misses a failure mode;
- a new command or workflow becomes canonical;
- a new project hazard is discovered;
- a new best or bad practice is learned;
- an output/reference skill would otherwise become stale after a docs/spec/product change.

### Project Skills Index

Runtime skills grow incrementally: a skill is added when a SOW has run a repeatable procedure here
and its failure modes are known (decision recorded in
`.agents/sow/done/SOW-0001-20261201-bootstrap-sow.md`).

- `.agents/skills/project-redirects/`
  Trigger: mandatory before adding, changing or removing redirect rules (`static.toml`,
  `netlify.toml`, `config/redirect-policy.json`, `scripts/verify-redirect-graph.js`).
  Enforces: exact rules over wildcards, mirrored static sections, rendered one-hop targets, the
  Node.js 22 build gates and a deploy-preview check of every new rule.

Output/reference skills: none.

### Project-specific commands

- Node.js 22 (the version Netlify builds with, `netlify.toml` `NODE_VERSION`); dependencies through
  Yarn 1 with the committed `yarn.lock`: `yarn install --frozen-lockfile`.
- Production build with every post-build gate: `npm run build:netlify` (git history check,
  Docusaurus build, `scripts/run-post-build-gates.mjs`, non-production headers).
- Unit tests: `npx vitest run` (redirect and link gates: `npx vitest run src/seo`, which reads the
  rendered `build/`, so run a build first); vitest plus the
  node test runners: `npm run test:run`. The standalone link checker has its own dependencies and
  tests: `npm ci --prefix scripts/link-integrity --ignore-scripts` then
  `node --test tests/link_integrity.test.mjs`.
- Ingest tests: install the runtime dependencies pinned in
  `.learn_environment/ingest-requirements.txt` plus `pytest` (not pinned there), then run `pytest`
  from `ingest/`.
- Dependencies: the tracking inventory and coherence rules are in
  `.agents/sow/specs/dependencies.md`. A Node.js update changes `.devcontainer/Dockerfile`,
  `netlify.toml`, `static.toml` and the workflows together; after updating an Ask Nedi CDN library
  run `node scripts/nedi-cdn-assets.mjs --write`. Check them with
  `.github/workflows/dependency-coherence.yml`'s steps.
- Redirect rules: hand-maintained rules live in `static.toml`; the static section of `netlify.toml`
  mirrors it, and the dynamic section is written by `ingest/autogenerateRedirects.py`.
  `config/redirect-policy.json` and `scripts/verify-redirect-graph.js` are the redirect gates.

### Project-specific overrides

The sections below predate the SOW system and are preserved verbatim. They govern their areas;
the SOW contract above adds process without replacing them.

#### Link integrity contract

Implementation status: policy specified; enforcement is unsupported until the standalone GitHub
jobs and corresponding branch-protection settings exist.

Learn link validation is repository-owned and self-contained. This repository owns its checker
code, fixtures, workflows, schedule, artifacts, issue maintenance, branch-protection integration,
repair automation, implementation plan, and validation evidence. No Learn link-validation job may
fetch, import, vendor, or execute production code from `netdata/seo`, and Learn CI must not require
an SEO checkout, workflow, artifact, service, or repository permission. SEO may consume published
results for measurement, but it is never a production dependency.

Link validation has four distinct failure domains. Do not collapse them into one job or make a
Netlify build or deployment responsible for merge eligibility:

- **Same-site links:** rendered links whose destination is `learn.netdata.cloud`, including
  relative links, must resolve to an existing rendered path and fragment in the Learn build.
  Validate them in a standalone required GitHub job outside Netlify. A same-site failure blocks
  merging, while the deploy preview remains available.
- **Cross-Netdata-site links:** rendered links to another Netdata-owned site, including
  `www.netdata.cloud`, run in a distinct standalone advisory GitHub job outside Netlify. Findings
  remain visible but cannot block merging or deployment because coordinated source and target pull
  requests may merge in either order.
- **New third-party links:** a third-party target URL present in the pull-request rendered output
  but absent from the merge-base rendered output runs in a separate standalone advisory GitHub job
  outside Netlify. The pull-request job checks only these newly introduced targets; its findings
  cannot block merging or deployment.
- **Complete third-party reconciliation:** the full rendered third-party link inventory is checked
  by a Learn-owned weekly scheduled job, not by every pull request. Its issue and any repair pull
  request stay in this repository. Confirmation policy, issue lifecycle behavior, request policy,
  and optional AI-assisted repair require explicit user decisions before implementation.

#### Change discipline

- Keep the required same-site job independent from the advisory cross-site and third-party jobs.
- Do not weaken Docusaurus or CI link enforcement to make a pull request pass. Repair the owning
  source or its generator.
- Generated documentation must be repaired through its owning producer and normal ingestion path;
  do not hand-edit output that regeneration will replace.
- Use explicit file paths when staging changes; never stage the whole worktree.

#### Static build gate contract

- Learn installs the SEO-owned Node.js 22 gate as the published npm package
  `@netdata/site-build-gate` and runs it locally after Docusaurus. Its major version is the
  ruleset version and must match `config/site-build-gate-baseline.json`. CI and deployment do not
  fetch or execute the SEO repository.
- Learn declares `/docs/collecting-metrics/collectors` and
  `/docs/network-performance-monitoring/device-metrics/configuration/snmp-profile-format` as
  segment-safe integration route prefixes. The generic page-weight diagnostic excludes those
  routes; they remain subject to every non-weight rule, so this is not a whole-page validation
  bypass.
- `config/site-build-gate-baseline.json` contains only exact, reasoned current findings. Never add
  or widen an entry to make a build pass without an explicit policy decision.

#### Generated Prometheus profile metrics

Agent-generated Prometheus profile coverage is rendered as ordinary tables grouped by each
profile's top-level metric family. Learn identifies the exact generated table header only to apply
responsive wrapping; it does not add search, disclosure, or other interactive catalogue behavior.
Learn must not parse Agent profile source contracts or hand-edit generated integration pages.

### Preservation Notes

- `## Repository purpose` became `## Goals` (text unchanged).
- `## Link integrity contract`, `## Change discipline`, `## Static build gate contract` and
  `## Generated Prometheus profile metrics` are preserved verbatim under Project-specific overrides
  (heading level changed only).
- No content was removed.

Project SOW status: initialized
