import 'package:flutter/material.dart';

import 'core/routing/admin_router.dart';
import 'core/theme/admin_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LaporBencanaAdminApp());
}

class LaporBencanaAdminApp extends StatefulWidget {
  const LaporBencanaAdminApp({super.key});

  @override
  State<LaporBencanaAdminApp> createState() => _LaporBencanaAdminAppState();
}

class _LaporBencanaAdminAppState extends State<LaporBencanaAdminApp> {
  @override
  void initState() {
    super.initState();
    AdminRouter.session.restore();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin Lapor Bencana',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.light,
      initialRoute: AdminRoutes.initial,
      onGenerateRoute: AdminRouter.onGenerateRoute,
    );
  }
}
