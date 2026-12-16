import 'package:flutter/material.dart';

const _reportMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatReportDate(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')} '
      '${_reportMonths[local.month - 1]} ${local.year}';
}

String formatReportDateTime(DateTime value) {
  final local = value.toLocal();
  return '${formatReportDate(local)}, '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

DateTime? parseReportDateLabel(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final month = _reportMonths.indexWhere(
    (name) => name.toLowerCase() == parts[1].toLowerCase(),
  );
  final day = int.tryParse(parts[0]);
  final year = int.tryParse(parts[2]);
  if (day == null || month < 0 || year == null || day < 1 || day > 31) {
    return null;
  }
  return DateTime(year, month + 1, day);
}

String reportStatusLabel(String? status, {bool isSimulation = false}) {
  final value = status?.trim() ?? '';
  final normalized = value.toLowerCase();
  if (normalized.contains('selesai')) return 'Selesai';
  if (normalized.contains('tindak') || normalized.contains('proses')) {
    return 'Diproses';
  }
  if (normalized.contains('verifik')) return 'Diverifikasi';
  if (normalized.contains('kirim') || normalized.contains('dikirim')) {
    return 'Dikirim';
  }
  if (value.isNotEmpty) return value;
  return isSimulation ? 'Diproses' : 'Dikirim';
}

Color reportStatusColor(String status) => switch (status) {
  'Selesai' => const Color(0xFF0EAD58),
  'Diverifikasi' => const Color(0xFFEF8B2C),
  'Diproses' => const Color(0xFF1768C1),
  _ => const Color(0xFF1768C1),
};

Color reportStatusTint(String status) => switch (status) {
  'Selesai' => const Color(0xFFE2F5E9),
  'Diverifikasi' => const Color(0xFFFFF1DF),
  _ => const Color(0xFFE8F1FB),
};
