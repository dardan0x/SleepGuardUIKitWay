# F14 — Snapshot tests

> Updated by the AI after every task in this feature.

| Field | Value |
|-------|-------|
| **Status** | Done (CI on iOS 26.2 unverified until pushed) |
| **Priority** | P2 |
| **Milestone** | M4 |
| **Blocked By** | — |
| **Started** | 2026-12-04 |
| **Completed** | 2026-12-04 |
| **Feature Doc** | [f14-snapshot-tests.md](../features/f14-snapshot-tests.md) |

## Summary

How screens look is now tested: every brand's hosted tests compare five screens with reference pictures (swift-snapshot-testing 1.19.7, ADR 0015). The screens are built by their real factories over fakes and the seeded sample nights at a fixed date. Asked for by the owner on 2026-12-04, alongside the same for SnoreGuard's design system. The owner chose the scope: screens per brand here, components there.

## Tasks

One task, at the owner's request.

| ID | Task | Type | Status | Depends On | Where | Acceptance (short) |
|----|------|------|--------|------------|-------|--------------------|
| F14-T1 | Screen snapshots per brand | Testing / Infrastructure | Done | — | Apps/HostedTests, Project.swift, Tuist, CI, docs | 20 pictures (5 screens × 4 brands); stable over repeated runs; a broken theme colour fails; checks pass |

## Task Details

### F14-T1 — Screen snapshots per brand

| Field | Value |
|-------|-------|
| Arch Ref | ADR 0015, `docs/architecture/testing.md` |
| Branch | `feature/f14/t1-snapshot-tests` |
| Status | Done |
| Started | 2026-12-04 |
| Completed | 2026-12-04 |

**Acceptance Criteria:**
- [x] swift-snapshot-testing pinned (`exact: 1.19.7`); hosted tests declare it and `SleepDomainTestSupport`
- [x] `ScreenSnapshotTests`: History (empty, loaded), Session Detail, Last 7 Nights, Settings, built by their factories over fakes (Last 7 Nights directly: no clock in its factory)
- [x] Pictures for all four brands, each in its own theme; each brand passes twice or more after recording
- [x] A changed theme colour (Nocturne's card) fails Nocturne's pictures
- [x] ADR 0015; AGENTS.md and CLAUDE.md testing rule in sync; `docs/architecture/testing.md`
- [x] CI destination pinned to iOS 26.2
- [ ] CI run on the runner's iOS 26.2 (needs a push)

**Follow-ups:**
- Statistics dashboard and Trends read `Date()` themselves: give them a clock, then snapshot them.
- Settings' large title overlaps "PERMISSIONS" in the pictures; check whether the app shows the same.
