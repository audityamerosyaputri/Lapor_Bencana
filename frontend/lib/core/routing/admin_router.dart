import 'package:flutter/material.dart';

import '../../pages/admin_dashboard_page.dart';
import '../../pages/admin_aid_needs_page.dart';
import '../../pages/admin_audit_logs_page.dart';
import '../../pages/admin_disaster_map_page.dart';
import '../../pages/admin_evacuation_points_page.dart';
import '../../pages/admin_login_page.dart';
import '../../pages/admin_users_page.dart';
import '../../pages/admin_report_detail_page.dart';
import '../../pages/admin_reports_page.dart';
import '../../pages/admin_profile_page.dart';
import '../../pages/admin_analytics_page.dart';
import '../../services/admin_session.dart';

abstract final class AdminRoutes {
  static const initial = '/';
  static const login = '/login';
  static const dashboard = '/dashboard';
  static const reports = '/reports';
  static const evacuationPoints = '/evacuation-points';
  static const aidNeeds = '/aid-needs';
  static const disasterMap = '/disaster-map';
  static const users = '/users';
  static const auditLogs = '/audit-logs';
  static const profile = '/profile';
  static const analytics = '/analytics';

  static String reportDetail(int id) => '$reports/$id';
}

abstract final class AdminRouter {
  static final session = AdminSession();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final routeName = settings.name;
    final normalizedRoute = routeName ?? AdminRoutes.initial;
    final detailMatch = RegExp(r'^/reports/(\d+)$').firstMatch(normalizedRoute);
    final reportId = detailMatch == null
        ? null
        : int.tryParse(detailMatch.group(1)!);
    final page = _SessionRoute(routeName: normalizedRoute, reportId: reportId);
    return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
  }
}

class _SessionRoute extends StatefulWidget {
  const _SessionRoute({required this.routeName, this.reportId});

  final String routeName;
  final int? reportId;

  @override
  State<_SessionRoute> createState() => _SessionRouteState();
}

class _SessionRouteState extends State<_SessionRoute> {
  bool _redirectScheduled = false;

  void _redirect(String route) {
    if (_redirectScheduled) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pushReplacementNamed(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AdminRouter.session,
      builder: (context, _) {
        final session = AdminRouter.session;
        if (session.isChecking) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (session.isAuthenticated) {
          if (widget.reportId != null) {
            return AdminReportDetailPage(
              session: session,
              reportId: widget.reportId!,
            );
          }
          if (widget.routeName == AdminRoutes.dashboard) {
            return AdminDashboardPage(session: session);
          }
          if (widget.routeName == AdminRoutes.reports) {
            return AdminReportsPage(session: session);
          }
          if (widget.routeName == AdminRoutes.evacuationPoints) {
            return AdminEvacuationPointsPage(session: session);
          }
          if (widget.routeName == AdminRoutes.aidNeeds) {
            return AdminAidNeedsPage(session: session);
          }
          if (widget.routeName == AdminRoutes.disasterMap) {
            return AdminDisasterMapPage(session: session);
          }
          if (widget.routeName == AdminRoutes.users) {
            return AdminUsersPage(session: session);
          }
          if (widget.routeName == AdminRoutes.auditLogs) {
            return AdminAuditLogsPage(session: session);
          }
          if (widget.routeName == AdminRoutes.profile) {
            return AdminProfilePage(session: session);
          }
          if (widget.routeName == AdminRoutes.analytics) {
            return AdminAnalyticsPage(session: session);
          }
          _redirect(AdminRoutes.dashboard);
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (widget.routeName == AdminRoutes.login) {
          return const AdminLoginPage();
        }
        _redirect(AdminRoutes.login);
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
