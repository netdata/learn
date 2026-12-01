# SOW-0001 - Bootstrap the project-local SOW system

## Status

Status: completed

Sub-state: framework installed, existing instructions preserved, audit clean.

## Requirements

### Purpose

Give work in this repository a project-local Statement of Work system so that non-trivial changes
(redirect batches, ingest and gate changes, docs-site behavior) carry their analysis, decisions,
validation and follow-ups in the repository itself instead of in external notes.

### User Request

The user asked to bootstrap the SOW system in the Learn repository (2026-12-01), after redirect
work was tracked outside the repository.

### Assistant Understanding

Facts:

- Before this SOW the repository had `AGENTS.md` only: no `CLAUDE.md`, `GEMINI.md`, `.claude/`,
  `.agents/`, SOW files, specs, project skills or root `TODO*` files.
- `AGENTS.md` held four rule sections (link integrity contract, change discipline, static build gate
  contract, generated Prometheus profile metrics) and a repository purpose paragraph.

Inferences:

- Mode: existing stable project, bootstrapped incrementally. Specs and project skills are added by
  later SOWs when a slice is worked on and understood.

Unknowns:

- None.

### Acceptance Criteria

- `AGENTS.md` carries the SOW runtime contract and every pre-existing rule with its body text
  unchanged; headings may move under the new structure. Verified by comparing the preserved
  sections with the previous file.
- Cross-tool bridges exist: `CLAUDE.md -> AGENTS.md`, `GEMINI.md -> AGENTS.md`,
  `.claude/skills -> ../.agents/skills`. Verified with `ls -l` and the local audit.
- `.agents/sow/{specs,pending,current,done}/`, `SOW.template.md` and `audit.sh` exist. Verified by
  the local audit.

## Analysis

Sources checked:

- `AGENTS.md` at `origin/master` `8fff539e2`.
- Repository tree at the same commit (no instruction bridges, SOW or TODO files).
- `package.json`, `netlify.toml`, `.learn_environment/`, `ingest/`, `scripts/verify-redirect-graph.js`
  for the commands section.

Current state:

- Instructions existed only in `AGENTS.md`, unreadable by tools that look for `CLAUDE.md`/`GEMINI.md`.

Risks:

- Losing or rewording existing rules while merging the template. Mitigated by moving the sections
  with unchanged body text (one heading renamed, four demoted) and listing them in Preservation Notes.

## Pre-Implementation Gate

Status: ready

Problem / root-cause model:

- Work in this repository had no in-repository place for analysis, decisions and follow-ups;
  redirect batches were tracked in an external program file.

Evidence reviewed:

- `AGENTS.md` and the repository tree at `8fff539e2`; the commands in `package.json` and
  `netlify.toml`.

Affected contracts and surfaces:

- `AGENTS.md` (structure only; rules unchanged), new `CLAUDE.md`/`GEMINI.md` symlinks, new
  `.agents/` and `.claude/` trees. No site, build, ingest or CI behavior changes.

Existing patterns to reuse:

- The existing `AGENTS.md` rule sections, kept as project-specific overrides.

Risk and blast radius:

- Documentation-only for agents; no effect on the Docusaurus build, Netlify, ingest or CI.

Sensitive data handling plan:

- The bootstrap copies no logs, credentials or customer data. Durable text names repository paths
  and commands only.

Implementation plan:

1. Create the SOW directories, template, audit and bridges.
2. Merge the runtime contract into `AGENTS.md`, preserving every existing section.
3. Record this SOW and run the local audit.

Validation plan:

- `bash .agents/sow/audit.sh`; verify the preserved sections against the previous `AGENTS.md`.

Artifact impact plan:

- `AGENTS.md`: updated (runtime contract, commands, preserved sections).
- Runtime project skills: none created (see Decisions).
- Specs: none created (see Decisions).
- End-user/operator docs and skills: unaffected; the change is agent instructions only.
- SOW lifecycle: this SOW is created and completed in the bootstrap commit.

Open decisions:

- None.

## Implications And Decisions

1. Project skills and specs grow incrementally: none are written at bootstrap because no SOW has yet
   recorded a repeatable procedure with known failure modes here. The redirect-batch workflow is the
   first candidate once a SOW in this repository runs it.

## Plan

1. Install the framework files and bridges.
2. Merge `AGENTS.md`.
3. Audit and commit together with this SOW in `done/`.

## Execution Log

### 2026-12-01

- Installed `.agents/sow/` (template, audit, directories with placeholders), `.agents/skills/`,
  `.claude/skills`, `CLAUDE.md` and `GEMINI.md`.
- Merged the runtime contract into `AGENTS.md`; added Project-specific commands; preserved the four
  rule sections with unchanged body text and recorded the heading changes in Preservation Notes.

## Validation

Acceptance criteria evidence:

- Preserved sections compared with the previous `AGENTS.md`: body text identical; `## Repository purpose`
  was renamed `## Goals` and the four rule headings were demoted one level.
- Bridges and directories present; local audit result recorded below.

Tests or equivalent validation:

- `bash .agents/sow/audit.sh`: "SOW initialization complete and clean".

Real-use evidence:

- The local audit is the runnable part of this change; its run is recorded above.

Reviewer findings:

- None at commit time; PR review handled on the PR.

Same-failure search:

- No other instruction files exist in the repository that would need the same bridges.

Sensitive data gate:

- The new and changed files contain repository paths, commands and policy text only.

Artifact maintenance gate:

- AGENTS.md: updated as described.
- Runtime project skills: none; incremental growth decision above.
- Specs: none; incremental growth decision above.
- End-user/operator docs: unaffected; no published page or operator workflow changed.
- End-user/operator skills: none exist.
- SOW lifecycle: SOW-0001 completed and placed in `done/` in the bootstrap commit.

Specs update:

- None; no product behavior was described or changed.

Project skills update:

- None; see the incremental growth decision.

End-user/operator docs update:

- None; agent-facing instructions only.

End-user/operator skills update:

- None exist.

Lessons:

- Instructions kept only in `AGENTS.md` are invisible to tools that read `CLAUDE.md`; the bridges fix it.

Follow-up mapping:

- Project skills and specs: tracked by the incremental growth decision; each future SOW records
  whether it adds one. No deferred work remains.

## Outcome

The repository has a self-contained SOW system with all previous rules preserved.

## Lessons Extracted

- See Validation → Lessons.

## Followup

- None.
