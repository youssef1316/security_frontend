import 'package:web/web.dart' as web;

/// A same-origin (or dev cross-origin) navigation sends the session cookie. A
/// GET needs no CSRF token. The server answers with `Content-Disposition:
/// attachment`, so the file is saved, never shown inline (guidelines 17.2).
void clickDownloadAnchor(String url) {
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = ''
    ..rel = 'noopener';
  anchor.click();
}
