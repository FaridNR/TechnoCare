# Lightning Progress Stepper Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the 4-circle lightning-zigzag animated progress stepper in `ReportTicketCard` following Option A status colors.

**Architecture:** Extract pure geometry/color/state helpers (`stepCircleStates`, `buildLightningSegmentPath`, `extractAnimatedDashPaths`) alongside a stateful `_TicketProgressBar` with `SingleTickerProviderStateMixin` and `CustomPainter` in `lib/widgets/report_ticket_card.dart`, plus `TickerMode` gating for offstage tabs in `lib/main.dart`.

**Tech Stack:** Flutter SDK (`CustomPainter`, `PathMetric`, `AnimationController`, `TickerMode`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-30-lightning-stepper-design.md`

## Global Constraints
- Minimum contrast >= 3:1 for non-text UI boundaries and >= 4.5:1 for status text (`#475569`, `#2563EB`, `#B45309`, `#15803D` on `#FFFFFF`).
- Zero third-party animation dependencies (`ponytail`).
- Respect `MediaQuery.maybeDisableAnimationsOf(context)` (Reduce Motion).
- No overflow at 320px compact viewport width.

## Review Focus
- `selesai` status fills all 4 circles solid and renders all 3 lightning connectors solid with zero active ticker running.
- `ditolak` status keeps rendering `Ditolak Sarpras` without building any circle stepper ticker.
- Transitioning a ticket's `status` via `didUpdateWidget` starts/stops `AnimationController` without ticker leaks.
- Offstage tabs inside `MainPortalScreen` `IndexedStack` do not keep repeating tickers running unnecessarily.
- Zero `pumpAndSettle()` hangs in `test/widget_test.dart` when `StudentReportsListScreen` renders active cards.

---

### Task 1: TDD Red-Green for Circle States, Lightning Connectors & Reduce Motion
- [ ] Write failing widget tests in `test/widget_test.dart` covering `ReportTicketProgressStepper` (`CustomPaint` key, solid vs hollow circle rules for `dilaporkan` -> `selesai`, lightning zigzag painter phase updates across frames, `ditolak` fallback, `disableAnimations` guard, and 320px width no-overflow).
- [ ] Run `flutter test --plain-name "ReportTicketCard lightning circle progress stepper"` and confirm RED failure.
- [ ] Implement `TicketLightningProgressPainter` and stateful `_TicketProgressBar` in `lib/widgets/report_ticket_card.dart`, plus `TickerMode` in `lib/main.dart`, and adjust active-ticker test pumps in `test/widget_test.dart`.
- [ ] Run `flutter analyze --no-fatal-infos` and `flutter test -r expanded` and confirm 100% pass.

