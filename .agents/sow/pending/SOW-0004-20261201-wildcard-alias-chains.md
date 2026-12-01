# SOW-0004 - Detect wildcard aliases that turn into redirect chains

## Status

Status: open

Sub-state: recorded from the SOW-0002 reviews; awaiting a user decision before any work.

## Requirements

### Purpose

Keep every address served by a section wildcard (such as `/docs/snmp-traps/*`) a single hop away
from its page, even after later ingests rename pages under the wildcard's target prefix.

### User Request

None yet. Recorded so the finding is tracked, as `AGENTS.md` requires for deferred work.

### Assistant Understanding

Facts:

- `scripts/verify-redirect-graph.js` checks a wildcard's pinned historical routes and one synthetic
  suffix. It does not look for other redirect sources under the wildcard's target prefix.
- If ingest renames a page under `/docs/network-performance-monitoring/snmp-traps/`, the generator
  adds a redirect from the old name; the old `/docs/snmp-traps/...` alias then takes two hops.
- The gap already exists on master: children of the escaped notifications wildcard
  (`/docs/alerts-&amp;-notifications/*`), such as `configure-health-alerts`, reach a second redirect.
  SOW-0002 added an exact exception for the one child its batch made reachable.
- A renamed page among a relocated section's pinned routes makes ingest raise; the fix is an exact
  override above the section wildcard, which the verifier accepts since SOW-0002's fifth review.
  In scope here: `ingest/autogenerateRedirects.py` writes the legacy catalogue
  (`append_entries_to_json`) before `write_netlify_config` raises, so a failed ingest leaves the
  catalogue updated without the matching redirects (pre-existing order on master).
- The same-site link job (SOW-0003) would report a rendered link that ended on a missing page, but
  not a working two-hop chain.

Unknowns:

- Whether such chains should fail the build or be rewritten by the generator.

### Acceptance Criteria

- To be set with the user before the Pre-Implementation Gate.

## Analysis

- See Facts.

## Pre-Implementation Gate

Status: needs-user-decision

The gate's sections are filled once the user decides between failing the build and rewriting the
chains in the generator (see Unknowns); until then there is no plan to gate.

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
