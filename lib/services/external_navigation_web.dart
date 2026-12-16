import 'package:web/web.dart' as web;

Future<bool> openExternalUrl(String url) async {
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..target = '_blank'
    ..rel = 'noopener noreferrer';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  return true;
}
