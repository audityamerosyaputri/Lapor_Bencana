import 'admin_report.dart';

class AdminDashboardData {
  const AdminDashboardData({
    required this.totalReports,
    required this.statusCounts,
    required this.reports,
    required this.latestReports,
  });

  final int totalReports;
  final Map<String, int> statusCounts;
  final List<AdminReport> reports;
  final List<AdminReport> latestReports;
}
