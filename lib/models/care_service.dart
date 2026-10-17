import 'package:flutter/material.dart';

enum ServiceCategory {
  kesehatan,
  konseling,
  keamanan,
  advokasi,
}

class CareService {
  final String id;
  final String title;
  final ServiceCategory category;
  final String description;
  final IconData icon;
  final String location;
  final String operatingHours;

  const CareService({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.icon,
    required this.location,
    required this.operatingHours,
  });

  String get categoryLabel {
    switch (category) {
      case ServiceCategory.kesehatan:
        return 'Kesehatan';
      case ServiceCategory.konseling:
        return 'Konseling';
      case ServiceCategory.keamanan:
        return 'Keamanan';
      case ServiceCategory.advokasi:
        return 'Advokasi';
    }
  }
}

class EmergencyContact {
  final String id;
  final String name;
  final String department;
  final String phone;
  final String location;
  final bool isUrgent;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.department,
    required this.phone,
    required this.location,
    this.isUrgent = false,
  });
}

class IncidentReport {
  final String id;
  final String category;
  final String description;
  final String location;
  final DateTime timestamp;
  final bool isAnonymous;
  final String status;

  const IncidentReport({
    required this.id,
    required this.category,
    required this.description,
    required this.location,
    required this.timestamp,
    required this.isAnonymous,
    required this.status,
  });
}
