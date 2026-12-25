import 'package:web/web.dart' as web;

String webBasePath() {
  final path = Uri.parse(web.document.baseURI).path;
  if (path.isEmpty || path == '/') return '';
  return path.endsWith('/') ? path.substring(0, path.length - 1) : path;
}
