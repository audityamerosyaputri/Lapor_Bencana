import 'admin_report.dart';

class AdminReportListing {
  const AdminReportListing({
    required this.reports,
    required this.total,
    required this.perPage,
    required this.lastPage,
  });

  final List<AdminReport> reports;
  final int total;
  final int perPage;
  final int lastPage;
}
