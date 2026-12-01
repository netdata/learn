# SOW-0003 - Check where redirect wildcards lead

## Status

Status: open

Sub-state: recorded from the SOW-0002 reviews; awaiting a user decision before any work.

## Requirements

### Purpose

Make the link and redirect gates prove that a path matched by a redirect wildcard ends on a rendered
page, instead of treating the wildcard match itself as proof.

### User Request

None yet. Recorded so the findings below are tracked, as `AGENTS.md` requires for deferred work.

### Assistant Understanding

Facts (from the SOW-0002 reviews):

- `scripts/link-integrity/check.mjs` (the required same-site job) records redirect sources and
  treats a wildcard source match as an existing page, so a mistyped link under a wildcard prefix
  (for example `/docs/snmp-traps/quik-start`) passes it. Fragments on such links are not checked.
  The Netlify post-build rendered-link gate still fails any rendered link to a wildcard source.
  This applies to every wildcard, including the Network Flows one that predates SOW-0002.
- `scripts/verify-redirect-graph.js` checks a wildcard's pinned historical routes and one synthetic
  suffix. If ingest later renames a page under a wildcard's target prefix, the generated redirect
  from the old name makes the wildcard alias take two hops, and no check sees it.

Unknowns:

- Whether to fix both gates in one change, and whether the required job should fail or warn.

### Acceptance Criteria

- To be set with the user before the Pre-Implementation Gate.

## Analysis

- See Facts. Both gates already parse `netlify.toml`; the rendered route inventory exists in both.

## Pre-Implementation Gate

Status: not started. Blocked on the user's decision on scope (see Unknowns).

## Implications And Decisions

- None yet.

## Plan

- Not yet planned.

## Execution Log

- None.

## Validation

- Not started.

## Outcome

- Pending.

## Lessons Extracted

- Pending.

## Followup

- None yet.
