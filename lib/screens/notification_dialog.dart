import 'package:flutter/material.dart';
import '../state/facility_repository.dart';
import '../theme/app_theme.dart';
import 'report_detail_screen.dart';

class NotificationSheet extends StatelessWidget {
  final FacilityRepository repository;

  const NotificationSheet({super.key, required this.repository});

  static void show(BuildContext context, FacilityRepository repository) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => NotificationSheet(repository: repository),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final notifications = repository.notifications;

        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined, color: AppTheme.primary, size: 22),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Pemberitahuan Laporan',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (repository.unreadNotificationCount > 0)
                        TextButton(
                          onPressed: () => repository.markNotificationsAsRead(),
                          child: const Text('Tandai Dibaca'),
                        ),
                    ],
                  ),
                  const Divider(height: 16, color: AppTheme.border),
                  Expanded(
                    child: notifications.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum ada notifikasi baru.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: notifications.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (context, idx) {
                              final notif = notifications[idx];
                              return Card(
                                color: notif.isRead ? Colors.white : AppTheme.primaryContainer.withValues(alpha: 0.4),
                                child: ListTile(
                                  onTap: () {
                                    repository.markNotificationAsRead(notif.id);
                                    final matchingReport = repository.reports
                                        .where((r) => r.code == notif.reportCode)
                                        .firstOrNull;
                                    if (Navigator.canPop(context)) Navigator.pop(context);
                                    if (matchingReport == null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Tiket ${notif.reportCode} tidak ditemukan.'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                      return;
                                    }
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReportDetailScreen(
                                          reportId: matchingReport.id,
                                          repository: repository,
                                        ),
                                      ),
                                    );
                                  },
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.article_outlined, color: AppTheme.primary, size: 18),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          notif.title,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _formatNotificationTime(notif.timestamp),
                                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                      ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 2),
                                      Text(
                                        notif.message,
                                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Tiket: ${notif.reportCode} • Ketuk untuk lihat linimasa',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatNotificationTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}j lalu';
    } else {
      return '${dt.day}/${dt.month}';
    }
  }
}
