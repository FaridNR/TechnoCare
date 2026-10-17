import 'package:flutter/material.dart';
import '../data/facility_mock_data.dart';
import '../models/facility_models.dart';

enum UserRole {
  mahasiswa,
  adminSarpras,
}

class FacilityRepository extends ChangeNotifier {
  UserRole currentRole = UserRole.mahasiswa;

  // Profil Aktif Mahasiswa UM
  final String currentUserName = 'Farid Noor Rahman';
  final String currentUserNim = '2411001';
  final String currentUserClass = 'IFB5J';
  final String currentUserEmail = 'farid.2411001@student.universitasmulia.ac.id';

  // Profil Admin Sarpras UM
  final String adminName = 'Pak Dedi Kurniawan';
  final String adminRoleTitle = 'Kepala Unit Sarana & Prasarana UM';

  final List<FacilityReport> _reports = [];
  final List<InAppNotification> _notifications = [];

  FacilityRepository() {
    _reports.addAll(FacilityMockData.initialReports());
    _notifications.addAll(FacilityMockData.initialNotifications());
  }

  List<FacilityReport> get reports => List.unmodifiable(_reports);
  List<InAppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  void switchRole(UserRole role) {
    currentRole = role;
    notifyListeners();
  }

  void markNotificationsAsRead() {
    for (var n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  // Buat Laporan Baru (FR-02)
  FacilityReport createReport({
    required String categoryId,
    required String categoryName,
    required String building,
    required int floor,
    required String room,
    required String title,
    required String description,
    ReportPriority priority = ReportPriority.sedang,
    List<String> photos = const [],
  }) {
    final now = DateTime.now();
    final nextNumber = (_reports.length + 1).toString().padLeft(4, '0');
    final code = 'LP-${now.year}-$nextNumber';

    final newReport = FacilityReport(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      code: code,
      reporterName: currentUserName,
      reporterNim: currentUserNim,
      categoryId: categoryId,
      categoryName: categoryName,
      building: building,
      floor: floor,
      room: room,
      title: title,
      description: description,
      priority: priority,
      status: ReportStatus.dilaporkan,
      photos: photos,
      createdAt: now,
      updatedAt: now,
      timeline: [
        ReportTimelineEntry(
          status: ReportStatus.dilaporkan,
          actor: '$currentUserName ($currentUserNim)',
          role: 'Mahasiswa Pelapor',
          note: 'Laporan kerusakan fasilitas berhasil dikirim ke unit sarpras.',
          timestamp: now,
        ),
      ],
    );

    _reports.insert(0, newReport);

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: code,
        title: 'Laporan $code Diterima',
        message: 'Laporan kerusakan "$title" di $room berhasil terdaftar.',
        timestamp: now,
      ),
    );

    notifyListeners();
    return newReport;
  }

  // Cari Laporan Serupa di Lokasi & Kategori yang Sama (Deteksi Duplikat FR-06)
  List<FacilityReport> findSimilarActiveReports({
    required String building,
    required String room,
    required String categoryId,
  }) {
    return _reports.where((r) {
      final isSameLocation = r.building == building && r.room == room;
      final isSameCategory = r.categoryId == categoryId;
      final isActive = r.status != ReportStatus.selesai && r.status != ReportStatus.ditolak;
      return isSameLocation && isSameCategory && isActive;
    }).toList();
  }

  // Dukung Laporan yang Sudah Ada ("Saya Juga Mengalami" FR-06)
  void supportExistingReport(String reportId) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    report.meTooCount += 1;
    report.updatedAt = DateTime.now();

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_sup_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Kamu Ikut Memantau ${report.code}',
        message: 'Kamu menambahkan dukungan untuk kendala di ${report.room}. Update progres akan otomatis kamu terima.',
        timestamp: DateTime.now(),
      ),
    );

    notifyListeners();
  }

  // Update Status oleh Admin Sarpras (FR-11)
  void updateReportStatus({
    required String reportId,
    required ReportStatus nextStatus,
    required String note,
    String? assignedTechnician,
    ReportPriority? priority,
    String? proofPhotoUrl,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = nextStatus;
    report.updatedAt = now;

    if (assignedTechnician != null && assignedTechnician.isNotEmpty) {
      report.assignedTechnician = assignedTechnician;
    }
    if (priority != null) {
      report.priority = priority;
    }
    if (proofPhotoUrl != null && proofPhotoUrl.isNotEmpty) {
      report.proofPhotos.add(proofPhotoUrl);
    }
    if (nextStatus == ReportStatus.selesai) {
      report.resolvedAt = now;
    }

    report.timeline.add(
      ReportTimelineEntry(
        status: nextStatus,
        actor: adminName,
        role: adminRoleTitle,
        note: note,
        timestamp: now,
        proofPhotoUrl: proofPhotoUrl,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_stat_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Status ${report.code}: ${nextStatus.label}',
        message: note,
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  // Mahasiswa Konfirmasi Selesai & Beri Rating (FR-07)
  void completeReportByStudent({
    required String reportId,
    required int rating,
    required String comment,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = ReportStatus.selesai;
    report.resolvedAt = now;
    report.updatedAt = now;
    report.rating = rating;
    report.ratingComment = comment;

    report.timeline.add(
      ReportTimelineEntry(
        status: ReportStatus.selesai,
        actor: currentUserName,
        role: 'Mahasiswa Pelapor',
        note: 'Dikonfirmasi selesai oleh mahasiswa dengan rating $rating bintang: "$comment"',
        timestamp: now,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_rate_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Laporan ${report.code} Ditutup',
        message: 'Terima kasih atas ulasan dan konfirmasi kamu.',
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  // Mahasiswa Buka Kembali Laporan (Reopen FR-07)
  void reopenReportByStudent({
    required String reportId,
    required String reason,
  }) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    final now = DateTime.now();

    report.status = ReportStatus.diproses;
    report.updatedAt = now;

    report.timeline.add(
      ReportTimelineEntry(
        status: ReportStatus.diproses,
        actor: currentUserName,
        role: 'Mahasiswa Pelapor',
        note: 'Laporan dibuka kembali oleh pelapor (Reopen). Alasan: $reason',
        timestamp: now,
      ),
    );

    _notifications.insert(
      0,
      InAppNotification(
        id: 'notif_reopen_${DateTime.now().millisecondsSinceEpoch}',
        reportCode: report.code,
        title: 'Laporan ${report.code} Dibuka Kembali',
        message: 'Laporan telah dikembalikan ke tim sarpras untuk penanganan ulang.',
        timestamp: now,
      ),
    );

    notifyListeners();
  }

  // Batalkan Laporan (FR-08)
  void cancelReportByStudent(String reportId) {
    final report = _reports.firstWhere((r) => r.id == reportId);
    if (report.status == ReportStatus.dilaporkan) {
      report.status = ReportStatus.ditolak;
      report.updatedAt = DateTime.now();
      report.timeline.add(
        ReportTimelineEntry(
          status: ReportStatus.ditolak,
          actor: currentUserName,
          role: 'Mahasiswa Pelapor',
          note: 'Laporan dibatalkan sendiri oleh mahasiswa pelapor.',
          timestamp: DateTime.now(),
        ),
      );
      notifyListeners();
    }
  }

  // Statistik untuk Pimpinan & Admin (FR-18)
  int get totalReports => _reports.length;
  int get activeReports => _reports.where((r) => r.status != ReportStatus.selesai && r.status != ReportStatus.ditolak).length;
  int get completedReports => _reports.where((r) => r.status == ReportStatus.selesai).length;
  int get inProgressReports => _reports.where((r) => r.status == ReportStatus.diproses).length;
  int get waitingReports => _reports.where((r) => r.status == ReportStatus.dilaporkan).length;
  int get fixedReports => _reports.where((r) => r.status == ReportStatus.diperbaiki).length;

  double get averageRating {
    final rated = _reports.where((r) => r.rating != null).toList();
    if (rated.isEmpty) return 4.5;
    final total = rated.fold<int>(0, (sum, r) => sum + (r.rating ?? 0));
    return total / rated.length;
  }
}
