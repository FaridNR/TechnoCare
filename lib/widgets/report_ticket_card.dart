import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../theme/app_theme.dart';

/// Kartu tiket seragam dengan hierarki visual jelas untuk role Mahasiswa dan Admin.
class ReportTicketCard extends StatelessWidget {
  final FacilityReport report;
  final IconData categoryIcon;
  final Color categoryColor;
  final String timeLabel;
  final bool showReporter;
  final bool showProgressStepper;
  final bool showUnratedHint;
  final VoidCallback onTap;
  final Widget? footerActions;

  const ReportTicketCard({
    super.key,
    required this.report,
    required this.categoryIcon,
    required this.categoryColor,
    required this.timeLabel,
    required this.onTap,
    this.showReporter = false,
    this.showProgressStepper = false,
    this.showUnratedHint = false,
    this.footerActions,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.border, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Zona 1: Ikon & Kategori + Kode Tiket + Badge Status
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(categoryIcon, size: 18, color: categoryColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.code,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          report.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(status: report.status),
                ],
              ),
              const SizedBox(height: 12),

              // Zona 2: Judul & Ringkasan Keluhan
              Text(
                report.title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  height: 1.3,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                report.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Zona 3: Panel Metadata Terstruktur (Lokasi, Pelapor, Teknisi, Lampiran)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.place_outlined, size: 15, color: AppTheme.primaryDark),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${report.building} • ${report.room}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeLabel,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (showReporter) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded, size: 15, color: AppTheme.textSecondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${report.reporterName} (${report.reporterNim})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (report.assignedTechnician != null &&
                        report.assignedTechnician!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.handyman_outlined, size: 15, color: AppTheme.primaryDark),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Teknisi: ${report.assignedTechnician}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (report.photos.isNotEmpty ||
                        report.proofPhotos.isNotEmpty ||
                        report.rating != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (report.photos.isNotEmpty)
                            _MetaTag(
                              icon: Icons.photo_outlined,
                              label: '${report.photos.length} Foto Kendala',
                              color: AppTheme.textSecondary,
                              bg: Colors.white,
                            ),
                          if (report.proofPhotos.isNotEmpty)
                            _MetaTag(
                              icon: Icons.verified_outlined,
                              label: 'Bukti Selesai',
                              color: AppTheme.primaryDark,
                              bg: AppTheme.primaryContainer,
                            ),
                          if (report.rating != null)
                            _MetaTag(
                              icon: Icons.star_rounded,
                              label: '${report.rating}/5',
                              color: const Color(0xFFB45309),
                              bg: const Color(0xFFFEF3C7),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Zona 4: Progress Stepper (Mahasiswa) & Aksi
              if (showProgressStepper) ...[
                const SizedBox(height: 12),
                _TicketProgressBar(
                  status: report.status,
                  isStudentConfirmed: report.isStudentConfirmed,
                  isCancelledByStudent: report.isCancelledByStudent,
                ),
              ],
              if (showUnratedHint &&
                  (report.isWaitingStudentConfirmation ||
                      (report.isTrulyCompleted && report.rating == null))) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: report.isWaitingStudentConfirmation
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: report.isWaitingStudentConfirmation
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFF86EFAC),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        report.isWaitingStudentConfirmation
                            ? Icons.verified_user_outlined
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: report.isWaitingStudentConfirmation
                            ? const Color(0xFF92400E)
                            : AppTheme.primaryDark,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          report.isWaitingStudentConfirmation
                              ? 'Ketuk untuk konfirmasi selesai & beri rating'
                              : 'Ketuk untuk memberi rating & ulasan kepuasan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: report.isWaitingStudentConfirmation
                                ? const Color(0xFF92400E)
                                : AppTheme.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (footerActions != null) ...[
                const SizedBox(height: 12),
                footerActions!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ReportStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: status.containerColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: status.color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 13, color: status.color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: status.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;

  const _MetaTag({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketProgressBar extends StatefulWidget {
  final ReportStatus status;
  final bool isStudentConfirmed;
  final bool isCancelledByStudent;

  const _TicketProgressBar({
    required this.status,
    required this.isStudentConfirmed,
    this.isCancelledByStudent = false,
  });

  @override
  State<_TicketProgressBar> createState() => _TicketProgressBarState();
}

class _TicketProgressBarState extends State<_TicketProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool get _shouldAnimate {
    if (widget.status == ReportStatus.selesai ||
        widget.status == ReportStatus.ditolak) {
      return false;
    }
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return !disableAnimations;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _TicketProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (_shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.status == ReportStatus.ditolak) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cancel_outlined, size: 14, color: AppTheme.urgentRed),
            const SizedBox(width: 6),
            Text(
              widget.isCancelledByStudent ? 'Dibatalkan Pelapor' : 'Ditolak Sarpras',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.urgentRed,
              ),
            ),
          ],
        ),
      );
    }

    final activeIndex = switch (widget.status) {
      ReportStatus.dilaporkan => 1,
      ReportStatus.diproses => 2,
      ReportStatus.diperbaiki => 3,
      ReportStatus.selesai => 4,
      ReportStatus.ditolak => 0,
    };
    final isCompleted = widget.status == ReportStatus.selesai && widget.isStudentConfirmed;
    final isWaitingConfirmation =
        widget.status == ReportStatus.selesai && !widget.isStudentConfirmed;
    const stepLabels = ['Dilaporkan', 'Diproses', 'Diperbaiki', 'Selesai'];
    final stageColors = [
      ReportStatus.dilaporkan.color,
      ReportStatus.diproses.color,
      ReportStatus.diperbaiki.color,
      ReportStatus.selesai.color,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Progres laporan tahap $activeIndex dari 4: ${stepLabels[activeIndex - 1]}',
          child: RepaintBoundary(
            child: SizedBox(
              height: 24,
              width: double.infinity,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    key: const Key('lightning_progress_painter'),
                    painter: TicketLightningProgressPainter(
                      activeIndex: activeIndex,
                      isCompleted: isCompleted,
                      stageColors: stageColors,
                      dashPhase: _controller.value,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tahap $activeIndex/4: ${stepLabels[activeIndex - 1]}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: widget.status.color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              isCompleted
                  ? 'Tuntas'
                  : (isWaitingConfirmation
                      ? 'Menunggu Konfirmasi'
                      : '${(activeIndex / 4 * 100).toInt()}%'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isWaitingConfirmation ? FontWeight.w700 : FontWeight.w600,
                color: isWaitingConfirmation
                    ? const Color(0xFFB45309)
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Painter 4 lingkaran status dengan konektor zigzag berbentuk petir dan dash bergerak.
class TicketLightningProgressPainter extends CustomPainter {
  final int activeIndex;
  final bool isCompleted;
  final List<Color> stageColors;
  final double dashPhase;

  const TicketLightningProgressPainter({
    required this.activeIndex,
    required this.isCompleted,
    required this.stageColors,
    required this.dashPhase,
  });

  static const double _circleRadius = 9.0;
  static const Color _mutedTrackColor = Color(0xFFCBD5E1);

  @override
  void paint(Canvas canvas, Size size) {
    if (stageColors.length < 4 || size.width <= 0) return;

    final cy = size.height / 2;
    const paddingX = _circleRadius + 2.0;
    final usableWidth = (size.width - paddingX * 2).clamp(0.0, size.width);
    final centers = List<double>.generate(
      4,
      (i) => paddingX + (usableWidth * (i / 3)),
    );

    // 1. Gambar 3 konektor petir di antara 4 lingkaran
    for (int i = 0; i < 3; i++) {
      final startX = centers[i] + _circleRadius + 2.5;
      final endX = centers[i + 1] - _circleRadius - 2.5;
      if (endX <= startX) continue;

      final boltPath = _buildLightningPath(startX, endX, cy);
      final isPassedSegment = isCompleted || i < activeIndex - 1;
      final isActiveOutgoing = !isCompleted && i == activeIndex - 1;

      if (isPassedSegment) {
        final solidPaint = Paint()
          ..color = stageColors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(boltPath, solidPaint);
      } else if (isActiveOutgoing) {
        final baseTrack = Paint()
          ..color = AppTheme.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(boltPath, baseTrack);

        final animatedPaint = Paint()
          ..color = stageColors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        _drawAnimatedDashedPath(canvas, boltPath, animatedPaint, dashPhase);
      } else {
        final upcomingPaint = Paint()
          ..color = _mutedTrackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(boltPath, upcomingPaint);
      }
    }

    // 2. Gambar 4 lingkaran status: penuh saat sudah lanjut/tuntas, putih beroutline saat aktif/belum
    for (int i = 0; i < 4; i++) {
      final center = Offset(centers[i], cy);
      final stepNumber = i + 1;
      final isFilled = isCompleted || stepNumber < activeIndex;
      final isCurrentActive = !isCompleted && stepNumber == activeIndex;
      final stageColor = stageColors[i];

      if (isFilled) {
        final fillPaint = Paint()
          ..color = stageColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, _circleRadius, fillPaint);
      } else {
        final innerPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, _circleRadius, innerPaint);

        final ringPaint = Paint()
          ..color = isCurrentActive ? stageColor : _mutedTrackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCurrentActive ? 2.6 : 1.8;
        canvas.drawCircle(center, _circleRadius, ringPaint);
      }
    }
  }

  Path _buildLightningPath(double startX, double endX, double cy) {
    final span = endX - startX;
    const amp = 5.5;
    return Path()
      ..moveTo(startX, cy)
      ..lineTo(startX + span * 0.22, cy - amp)
      ..lineTo(startX + span * 0.42, cy + amp * 0.85)
      ..lineTo(startX + span * 0.58, cy - amp * 0.85)
      ..lineTo(startX + span * 0.78, cy + amp)
      ..lineTo(endX, cy);
  }

  void _drawAnimatedDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double phase,
  ) {
    const dashLen = 6.0;
    const gapLen = 5.0;
    const period = dashLen + gapLen;
    final offset = phase * period;

    for (final metric in path.computeMetrics()) {
      double distance = offset - period;
      while (distance < metric.length) {
        final segStart = distance.clamp(0.0, metric.length);
        final segEnd = (distance + dashLen).clamp(0.0, metric.length);
        if (segEnd > segStart) {
          canvas.drawPath(metric.extractPath(segStart, segEnd), paint);
        }
        distance += period;
      }
    }
  }

  @override
  bool shouldRepaint(covariant TicketLightningProgressPainter oldDelegate) {
    return oldDelegate.activeIndex != activeIndex ||
        oldDelegate.isCompleted != isCompleted ||
        oldDelegate.dashPhase != dashPhase ||
        oldDelegate.stageColors != stageColors;
  }
}

IconData getReportCategoryIcon(
  String categoryId, {
  List<FacilityCategory>? categories,
}) {
  if (categories != null) {
    final matched = categories.where((c) => c.id == categoryId).firstOrNull;
    if (matched != null) return matched.icon;
  }
  switch (categoryId) {
    case 'cat_ac':
      return Icons.ac_unit_rounded;
    case 'cat_net':
      return Icons.wifi_rounded;
    case 'cat_elec':
      return Icons.lightbulb_outline_rounded;
    case 'cat_proj':
      return Icons.videocam_outlined;
    case 'cat_furn':
      return Icons.chair_outlined;
    case 'cat_sani':
      return Icons.water_drop_outlined;
    case 'cat_bldg':
      return Icons.door_front_door_outlined;
    case 'cat_clean':
      return Icons.cleaning_services_outlined;
    default:
      return Icons.build_circle_outlined;
  }
}

Color getReportCategoryColor(String categoryId) {
  switch (categoryId) {
    case 'cat_ac':
      return const Color(0xFF0284C7);
    case 'cat_net':
      return const Color(0xFF4F46E5);
    case 'cat_elec':
      return const Color(0xFFD97706);
    case 'cat_proj':
      return const Color(0xFF7C3AED);
    case 'cat_furn':
      return const Color(0xFFB45309);
    case 'cat_sani':
      return const Color(0xFF0D9488);
    case 'cat_bldg':
      return const Color(0xFF475569);
    case 'cat_clean':
      return const Color(0xFF059669);
    default:
      return const Color(0xFF15803D);
  }
}
