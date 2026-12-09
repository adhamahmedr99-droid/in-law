import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Opens the rendered A4 sheet in its own browser tab, where it can be checked
/// at full size and printed or saved as PDF through the browser print dialog.
/// Returns false if the browser blocked the new tab.
bool openSheet(String html) {
  final blob = web.Blob([html.toJS].toJS, web.BlobPropertyBag(type: 'text/html;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  return web.window.open(url, '_blank') != null;
}
