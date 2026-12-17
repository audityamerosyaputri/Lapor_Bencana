part of '../main.dart';

Future<void> _permissionSettingsPrompt(
  BuildContext context, {
  required String title,
  required String message,
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title),
    content: Text(message),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Nanti'),
      ),
      if (!kIsWeb)
        TextButton(
          onPressed: () async {
            Navigator.pop(dialogContext);
            try {
              await geo.Geolocator.openAppSettings();
            } catch (_) {
              if (context.mounted) {
                await _message(
                  context,
                  'Pengaturan tidak terbuka',
                  'Buka Pengaturan perangkat dan izinkan akses untuk aplikasi ini.',
                );
              }
            }
          },
          child: const Text('Buka pengaturan'),
        ),
    ],
  ),
);

Future<void> _message(BuildContext context, String title, String message) =>
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
