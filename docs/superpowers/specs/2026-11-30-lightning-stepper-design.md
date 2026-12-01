# Lightning Progress Stepper Design

- **Goal:** Replace the 4-segment horizontal bar in `_TicketProgressBar` ([report_ticket_card.dart](file:///Users/faridnoorrahman/Desktop/Hermes/TechnoCare/lib/widgets/report_ticket_card.dart)) with 4 colored stage circles connected by zigzag lightning paths featuring animated flowing dashes from the active stage toward the next stage.
- **Colors (Option A - Synced with App Status):** `Dilaporkan` (`#475569` Slate), `Diproses` (`#2563EB` Blue), `Diperbaiki` (`#B45309` Amber/Orange), `Selesai` (`#15803D` Green).
- **Circle States:**
  - Active in-progress stage: stage-colored stroke ring, white interior.
  - Completed stages (and all 4 when `selesai`): solid stage-colored fill.
  - Upcoming stages: `#CBD5E1` outline, white interior.
- **Connectors & Motion:** Zigzag lightning bolt path between circles rendered with Flutter `CustomPainter` + `PathMetric` dash extraction (zero third-party dependencies). Completed segments render solid; the active outgoing segment animates flowing dashes along the lightning path (`AnimationController`), paused when `disableAnimations` is true or status is `selesai`/`ditolak`.
- **Fallback:** `ditolak` continues rendering the `Ditolak Sarpras` status badge. The `Tahap X/4` and percentage row below remains intact for accessibility and scanability.

