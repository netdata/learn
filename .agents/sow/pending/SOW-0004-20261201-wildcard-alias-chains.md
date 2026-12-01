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
- Related build failure (fifth review of SOW-0002): if ingest renames a page among a relocated
  section's pinned routes, `ingest/autogenerateRedirects.py` `write_netlify_config` raises because
  the static wildcard computes the old destination, and it does so after the legacy catalogue was
  already written. The exact exception that would fix it is rejected by
  `scripts/verify-redirect-graph.js`, which requires each pinned route to land on
  `target_prefix + suffix`. The same applies to Network Flows on master.
- The same-site link job (SOW-0003) would report a rendered link that ended on a missing page, but
  not a working two-hop chain.

Unknowns:

- Whether such chains should fail the build or be rewritten by the generator.
- How a renamed pinned route should be resolved: an exact exception the verifier accepts when it
  lands on a rendered page in one hop, or a generator change.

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
