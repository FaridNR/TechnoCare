import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/facility_models.dart';
import 'facility_mock_data.dart';

class FacilityDatabaseSnapshot {
  final List<AppUser> users;
  final List<String> buildings;
  final List<FacilityCategory> categories;
  final List<FacilityReport> reports;
  final List<InAppNotification> notifications;

  const FacilityDatabaseSnapshot({
    required this.users,
    required this.buildings,
    required this.categories,
    required this.reports,
    required this.notifications,
  });
}

/// Pengelola database SQLite lokal untuk aplikasi TechnoCare.
class FacilityDatabase {
  static const String _dbName = 'techno_care.db';
  static const int _dbVersion = 7;

  static const List<IconData> _knownIcons = [
    Icons.ac_unit,
    Icons.wifi,
    Icons.lightbulb_outline,
    Icons.videocam_outlined,
    Icons.chair_outlined,
    Icons.water_drop_outlined,
    Icons.door_front_door_outlined,
    Icons.cleaning_services_outlined,
    Icons.electrical_services_rounded,
    Icons.laptop_chromebook_rounded,
    Icons.desk_rounded,
    Icons.elevator_rounded,
    Icons.build_circle_outlined,
    Icons.category_outlined,
  ];

  final String? dbPath;
  final DatabaseFactory? factory;
  Database? _db;

  FacilityDatabase({this.dbPath, this.factory});

  static IconData _iconFromCodePoint(int codePoint) {
    for (final icon in _knownIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.category_outlined;
  }

  /// Membuka koneksi database SQLite dan membuat skema tabel jika belum ada.
  Future<Database?> open() async {
    if (_db != null && _db!.isOpen) return _db;
    if (kIsWeb && factory == null) return null;

    final activeFactory = factory ?? databaseFactory;
    final resolvedPath = dbPath ?? p.join(await getDatabasesPath(), _dbName);

    _db = await activeFactory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.update(
              'users',
              {'username': '112233'},
              where: 'id = ? AND username = ?',
              whereArgs: ['u_admin', 'admin'],
            );
          }
          if (oldVersion < 3) {
            final cols = await db.rawQuery('PRAGMA table_info(reports)');
            final hasPriority = cols.any((c) => c['name'] == 'priority');
            if (hasPriority) {
              await db.execute('''
                CREATE TABLE reports_new (
                  id TEXT PRIMARY KEY,
                  code TEXT NOT NULL,
                  reporter_name TEXT NOT NULL,
                  reporter_nim TEXT NOT NULL,
                  category_id TEXT NOT NULL,
                  category_name TEXT NOT NULL,
                  building TEXT NOT NULL,
                  room TEXT NOT NULL,
                  title TEXT NOT NULL,
                  description TEXT NOT NULL,
                  status TEXT NOT NULL,
                  assigned_technician TEXT,
                  photos_json TEXT NOT NULL,
                  proof_photos_json TEXT NOT NULL,
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER NOT NULL,
                  resolved_at INTEGER,
                  rating INTEGER,
                  rating_comment TEXT,
                  me_too_count INTEGER NOT NULL DEFAULT 1
                )
              ''');
              await db.execute('''
                INSERT INTO reports_new (
                  id, code, reporter_name, reporter_nim, category_id,
                  category_name, building, room, title, description, status,
                  assigned_technician, photos_json, proof_photos_json,
                  created_at, updated_at, resolved_at, rating, rating_comment,
                  me_too_count
                )
                SELECT
                  id, code, reporter_name, reporter_nim, category_id,
                  category_name, building, room, title, description, status,
                  assigned_technician, photos_json, proof_photos_json,
                  created_at, updated_at, resolved_at, rating, rating_comment,
                  me_too_count
                FROM reports
              ''');
              await db.execute(
                'CREATE TABLE report_timeline_bak AS SELECT * FROM report_timeline',
              );
              await db.execute('DROP TABLE report_timeline');
              await db.execute('DROP TABLE reports');
              await db.execute('ALTER TABLE reports_new RENAME TO reports');
              await db.execute('''
                CREATE TABLE report_timeline (
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  report_id TEXT NOT NULL,
                  status TEXT NOT NULL,
                  actor TEXT NOT NULL,
                  role TEXT NOT NULL,
                  note TEXT NOT NULL,
                  timestamp INTEGER NOT NULL,
                  proof_photo_url TEXT,
                  FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
                )
              ''');
              await db.execute('''
                INSERT INTO report_timeline (
                  id, report_id, status, actor, role, note, timestamp, proof_photo_url
                )
                SELECT
                  id, report_id, status, actor, role, note, timestamp, proof_photo_url
                FROM report_timeline_bak
              ''');
              await db.execute('DROP TABLE report_timeline_bak');
            }
          }
          if (oldVersion < 4) {
            final cols = await db.rawQuery('PRAGMA table_info(reports)');
            final hasSupporters = cols.any((c) => c['name'] == 'supporters_json');
            if (!hasSupporters) {
              await db.execute(
                "ALTER TABLE reports ADD COLUMN supporters_json TEXT NOT NULL DEFAULT '[]'",
              );
            }
          }
          if (oldVersion < 5) {
            final notifCols = await db.rawQuery('PRAGMA table_info(notifications)');
            if (!notifCols.any((c) => c['name'] == 'recipient_scope')) {
              await db.execute(
                "ALTER TABLE notifications ADD COLUMN recipient_scope TEXT NOT NULL DEFAULT 'all'",
              );
            }
            if (!notifCols.any((c) => c['name'] == 'is_popup_shown')) {
              await db.execute(
                'ALTER TABLE notifications ADD COLUMN is_popup_shown INTEGER NOT NULL DEFAULT 1',
              );
            }
            final userRows = await db.query('users', columns: ['id', 'password']);
            for (final row in userRows) {
              final pwd = row['password'] as String;
              if (!PasswordSecurity.isHashed(pwd)) {
                await db.update(
                  'users',
                  {'password': PasswordSecurity.hash(pwd)},
                  where: 'id = ?',
                  whereArgs: [row['id']],
                );
              }
            }
          }
          if (oldVersion < 6) {
            final reportCols = await db.rawQuery('PRAGMA table_info(reports)');
            if (!reportCols.any((c) => c['name'] == 'is_student_confirmed')) {
              await db.execute(
                'ALTER TABLE reports ADD COLUMN is_student_confirmed INTEGER NOT NULL DEFAULT 0',
              );
            }
          }
          if (oldVersion < 7) {
            final existingTech = await db.query(
              'users',
              where: 'username = ? OR role = ?',
              whereArgs: ['445566', UserRole.teknisi.name],
              limit: 1,
            );
            if (existingTech.isEmpty) {
              await db.insert('users', {
                'id': 'u_teknisi',
                'username': '445566',
                'password': PasswordSecurity.hash('123456'),
                'role': UserRole.teknisi.name,
                'name': 'Teknisi Sarpras',
                'nim': null,
                'prodi': 'Umum & Multi-Bidang',
              });
            }
          }
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE users (
              id TEXT PRIMARY KEY,
              username TEXT NOT NULL UNIQUE,
              password TEXT NOT NULL,
              role TEXT NOT NULL,
              name TEXT NOT NULL,
              nim TEXT,
              prodi TEXT
            )
          ''');

          await db.execute('''
            CREATE TABLE buildings (
              name TEXT PRIMARY KEY,
              sort_order INTEGER NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE categories (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              icon_code_point INTEGER NOT NULL,
              sort_order INTEGER NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE reports (
              id TEXT PRIMARY KEY,
              code TEXT NOT NULL,
              reporter_name TEXT NOT NULL,
              reporter_nim TEXT NOT NULL,
              category_id TEXT NOT NULL,
              category_name TEXT NOT NULL,
              building TEXT NOT NULL,
              room TEXT NOT NULL,
              title TEXT NOT NULL,
              description TEXT NOT NULL,
              status TEXT NOT NULL,
              assigned_technician TEXT,
              photos_json TEXT NOT NULL,
              proof_photos_json TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              resolved_at INTEGER,
              rating INTEGER,
              rating_comment TEXT,
              me_too_count INTEGER NOT NULL DEFAULT 1,
              supporters_json TEXT NOT NULL DEFAULT '[]',
              is_student_confirmed INTEGER NOT NULL DEFAULT 0
            )
          ''');

          await db.execute('''
            CREATE TABLE report_timeline (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              report_id TEXT NOT NULL,
              status TEXT NOT NULL,
              actor TEXT NOT NULL,
              role TEXT NOT NULL,
              note TEXT NOT NULL,
              timestamp INTEGER NOT NULL,
              proof_photo_url TEXT,
              FOREIGN KEY (report_id) REFERENCES reports(id) ON DELETE CASCADE
            )
          ''');

          await db.execute('''
            CREATE TABLE notifications (
              id TEXT PRIMARY KEY,
              report_code TEXT NOT NULL,
              title TEXT NOT NULL,
              message TEXT NOT NULL,
              timestamp INTEGER NOT NULL,
              recipient_scope TEXT NOT NULL DEFAULT 'all',
              is_read INTEGER NOT NULL DEFAULT 0,
              is_popup_shown INTEGER NOT NULL DEFAULT 0
            )
          ''');
        },
      ),
    );

    await _seedIfEmpty(_db!);
    return _db;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> _seedIfEmpty(Database db) async {
    await db.transaction((txn) async {
      final userCount = Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM users'),
          ) ??
          0;
      if (userCount == 0) {
        for (final user in FacilityMockData.initialUsers()) {
          await txn.insert('users', _userToMap(user));
        }
      }

      final buildingCount = Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM buildings'),
          ) ??
          0;
      if (buildingCount == 0) {
        final buildings = FacilityMockData.buildings;
        for (int i = 0; i < buildings.length; i++) {
          await txn.insert('buildings', {
            'name': buildings[i],
            'sort_order': i,
          });
        }
      }

      final categoryCount = Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM categories'),
          ) ??
          0;
      if (categoryCount == 0) {
        final categories = FacilityMockData.categories;
        for (int i = 0; i < categories.length; i++) {
          await txn.insert('categories', {
            'id': categories[i].id,
            'name': categories[i].name,
            'icon_code_point': categories[i].icon.codePoint,
            'sort_order': i,
          });
        }
      }
    });
  }

  /// Memuat seluruh data dari SQLite ke memori repository.
  Future<FacilityDatabaseSnapshot?> loadAll() async {
    final db = await open();
    if (db == null) return null;

    final userRows = await db.query('users');
    final buildingRows = await db.query('buildings', orderBy: 'sort_order ASC');
    final categoryRows = await db.query('categories', orderBy: 'sort_order ASC');
    final reportRows = await db.query('reports', orderBy: 'created_at DESC');
    final timelineRows = await db.query(
      'report_timeline',
      orderBy: 'timestamp ASC, id ASC',
    );
    final notificationRows = await db.query(
      'notifications',
      orderBy: 'timestamp DESC',
    );

    final timelinesByReport = <String, List<ReportTimelineEntry>>{};
    for (final row in timelineRows) {
      final reportId = row['report_id'] as String;
      timelinesByReport.putIfAbsent(reportId, () => []).add(
            ReportTimelineEntry(
              status: _enumByName(
                ReportStatus.values,
                row['status'] as String,
                ReportStatus.dilaporkan,
              ),
              actor: row['actor'] as String,
              role: row['role'] as String,
              note: row['note'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                row['timestamp'] as int,
              ),
              proofPhotoUrl: row['proof_photo_url'] as String?,
            ),
          );
    }

    final users = userRows.map(_userFromMap).toList();
    final buildings = buildingRows.map((r) => r['name'] as String).toList();
    final categories = categoryRows
        .map(
          (r) => FacilityCategory(
            id: r['id'] as String,
            name: r['name'] as String,
            icon: _iconFromCodePoint(r['icon_code_point'] as int),
          ),
        )
        .toList();

    final reports = reportRows.map((r) {
      final id = r['id'] as String;
      return FacilityReport(
        id: id,
        code: r['code'] as String,
        reporterName: r['reporter_name'] as String,
        reporterNim: r['reporter_nim'] as String,
        categoryId: r['category_id'] as String,
        categoryName: r['category_name'] as String,
        building: r['building'] as String,
        room: r['room'] as String,
        title: r['title'] as String,
        description: r['description'] as String,
        status: _enumByName(
          ReportStatus.values,
          r['status'] as String,
          ReportStatus.dilaporkan,
        ),
        isStudentConfirmed: (r['is_student_confirmed'] as int?) == 1,
        assignedTechnician: r['assigned_technician'] as String?,
        photos: List<String>.from(
          jsonDecode(r['photos_json'] as String) as List<dynamic>,
        ),
        proofPhotos: List<String>.from(
          jsonDecode(r['proof_photos_json'] as String) as List<dynamic>,
        ),
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int),
        resolvedAt: r['resolved_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(r['resolved_at'] as int)
            : null,
        timeline: timelinesByReport[id] ?? [],
        rating: r['rating'] as int?,
        ratingComment: r['rating_comment'] as String?,
        meTooCount: r['me_too_count'] as int,
        supporterNims: r['supporters_json'] != null
            ? List<String>.from(
                jsonDecode(r['supporters_json'] as String) as List<dynamic>,
              )
            : <String>[],
      );
    }).toList();

    final notifications = notificationRows
        .map(
          (r) => InAppNotification(
            id: r['id'] as String,
            reportCode: r['report_code'] as String,
            title: r['title'] as String,
            message: r['message'] as String,
            timestamp: DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int),
            recipientScope: (r['recipient_scope'] as String?) ?? 'all',
            isRead: (r['is_read'] as int) == 1,
            isPopupShown: (r['is_popup_shown'] as int?) == 1,
          ),
        )
        .toList();

    return FacilityDatabaseSnapshot(
      users: users,
      buildings: buildings,
      categories: categories,
      reports: reports,
      notifications: notifications,
    );
  }

  // Operasi pengguna
  Future<void> insertUser(AppUser user) async {
    final db = await open();
    if (db == null) return;
    await db.insert(
      'users',
      _userToMap(user),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateUser(AppUser user) async {
    final db = await open();
    if (db == null) return;
    await db.update(
      'users',
      _userToMap(user),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<void> updateUserPassword(String id, String password) async {
    final db = await open();
    if (db == null) return;
    await db.update(
      'users',
      {'password': password},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteUser(String id) async {
    final db = await open();
    if (db == null) return;
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> syncReporterName(String nim, String newName) async {
    final db = await open();
    if (db == null) return;
    await db.update(
      'reports',
      {'reporter_name': newName},
      where: 'reporter_nim = ?',
      whereArgs: [nim],
    );
  }

  // Operasi master gedung dan kategori
  Future<void> insertBuilding(String name, int sortOrder) async {
    final db = await open();
    if (db == null) return;
    await db.insert(
      'buildings',
      {'name': name, 'sort_order': sortOrder},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> renameBuilding(String oldName, String newName) async {
    final db = await open();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.update(
        'buildings',
        {'name': newName},
        where: 'name = ?',
        whereArgs: [oldName],
      );
      await txn.update(
        'reports',
        {'building': newName},
        where: 'building = ?',
        whereArgs: [oldName],
      );
    });
  }

  Future<void> deleteBuilding(String name) async {
    final db = await open();
    if (db == null) return;
    await db.delete('buildings', where: 'name = ?', whereArgs: [name]);
  }

  Future<void> insertCategory(FacilityCategory category, int sortOrder) async {
    final db = await open();
    if (db == null) return;
    await db.insert(
      'categories',
      {
        'id': category.id,
        'name': category.name,
        'icon_code_point': category.icon.codePoint,
        'sort_order': sortOrder,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCategory(FacilityCategory category) async {
    final db = await open();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.update(
        'categories',
        {
          'name': category.name,
          'icon_code_point': category.icon.codePoint,
        },
        where: 'id = ?',
        whereArgs: [category.id],
      );
      await txn.update(
        'reports',
        {'category_name': category.name},
        where: 'category_id = ?',
        whereArgs: [category.id],
      );
    });
  }

  Future<void> deleteCategory(String id) async {
    final db = await open();
    if (db == null) return;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // Operasi laporan, linimasa, dan notifikasi
  Future<void> insertReportWithTimelineAndNotification({
    required FacilityReport report,
    required List<ReportTimelineEntry> timelineEntries,
    required InAppNotification notification,
  }) async {
    final db = await open();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.insert('reports', _reportToMap(report));
      for (final entry in timelineEntries) {
        await txn.insert('report_timeline', _timelineToMap(report.id, entry));
      }
      await txn.insert('notifications', _notificationToMap(notification));
    });
  }

  Future<void> updateReportAndAppendEvents({
    required FacilityReport report,
    ReportTimelineEntry? newTimelineEntry,
    List<InAppNotification> newNotifications = const [],
  }) async {
    final db = await open();
    if (db == null) return;
    await db.transaction((txn) async {
      await txn.update(
        'reports',
        _reportToMap(report),
        where: 'id = ?',
        whereArgs: [report.id],
      );
      if (newTimelineEntry != null) {
        await txn.insert(
          'report_timeline',
          _timelineToMap(report.id, newTimelineEntry),
        );
      }
      for (final notif in newNotifications) {
        await txn.insert(
          'notifications',
          _notificationToMap(notif),
        );
      }
    });
  }

  Future<void> markAllNotificationsRead(String scope) async {
    final db = await open();
    if (db == null) return;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: "recipient_scope = ? OR recipient_scope = 'all'",
      whereArgs: [scope],
    );
  }

  Future<void> markNotificationRead(String id) async {
    final db = await open();
    if (db == null) return;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markNotificationsPopupShown(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await open();
    if (db == null) return;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE notifications SET is_popup_shown = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  // Mapping helpers
  Map<String, Object?> _userToMap(AppUser u) => {
        'id': u.id,
        'username': u.username,
        'password': u.password,
        'role': u.role.name,
        'name': u.name,
        'nim': u.nim,
        'prodi': u.prodi,
      };

  AppUser _userFromMap(Map<String, Object?> r) => AppUser(
        id: r['id'] as String,
        username: r['username'] as String,
        password: r['password'] as String,
        role: _enumByName(
          UserRole.values,
          r['role'] as String,
          UserRole.mahasiswa,
        ),
        name: r['name'] as String,
        nim: r['nim'] as String?,
        prodi: r['prodi'] as String?,
      );

  Map<String, Object?> _reportToMap(FacilityReport r) => {
        'id': r.id,
        'code': r.code,
        'reporter_name': r.reporterName,
        'reporter_nim': r.reporterNim,
        'category_id': r.categoryId,
        'category_name': r.categoryName,
        'building': r.building,
        'room': r.room,
        'title': r.title,
        'description': r.description,
        'status': r.status.name,
        'assigned_technician': r.assignedTechnician,
        'photos_json': jsonEncode(r.photos),
        'proof_photos_json': jsonEncode(r.proofPhotos),
        'created_at': r.createdAt.millisecondsSinceEpoch,
        'updated_at': r.updatedAt.millisecondsSinceEpoch,
        'resolved_at': r.resolvedAt?.millisecondsSinceEpoch,
        'rating': r.rating,
        'rating_comment': r.ratingComment,
        'me_too_count': r.meTooCount,
        'supporters_json': jsonEncode(r.supporterNims),
        'is_student_confirmed': r.isStudentConfirmed ? 1 : 0,
      };

  Map<String, Object?> _timelineToMap(
    String reportId,
    ReportTimelineEntry entry,
  ) =>
      {
        'report_id': reportId,
        'status': entry.status.name,
        'actor': entry.actor,
        'role': entry.role,
        'note': entry.note,
        'timestamp': entry.timestamp.millisecondsSinceEpoch,
        'proof_photo_url': entry.proofPhotoUrl,
      };

  Map<String, Object?> _notificationToMap(InAppNotification n) => {
        'id': n.id,
        'report_code': n.reportCode,
        'title': n.title,
        'message': n.message,
        'timestamp': n.timestamp.millisecondsSinceEpoch,
        'recipient_scope': n.recipientScope,
        'is_read': n.isRead ? 1 : 0,
        'is_popup_shown': n.isPopupShown ? 1 : 0,
      };

  T _enumByName<T extends Enum>(List<T> values, String name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}

