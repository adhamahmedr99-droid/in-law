import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// Lets the user choose a .json file and returns its text, or null if cancelled.
Future<String?> pickTextFile() {
  final done = Completer<String?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = '.json,application/json';
  input.onchange = ((web.Event _) {
    final f = input.files?.item(0);
    if (f == null) {
      if (!done.isCompleted) done.complete(null);
      return;
    }
    final r = web.FileReader();
    r.onload = ((web.Event _) {
      if (!done.isCompleted) done.complete((r.result as JSString).toDart);
    }).toJS;
    r.onerror = ((web.Event _) {
      if (!done.isCompleted) done.completeError('read failed');
    }).toJS;
    r.readAsText(f);
  }).toJS;
  input.oncancel = ((web.Event _) {
    if (!done.isCompleted) done.complete(null);
  }).toJS;
  input.click();
  return done.future;
}
