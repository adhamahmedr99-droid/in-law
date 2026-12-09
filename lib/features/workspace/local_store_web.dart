import 'package:web/web.dart' as web;

/// Reads a localStorage key on this origin. The old papers tool lives on the
/// same site, so its saved data is readable here, on this device only.
String? readLocal(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}
