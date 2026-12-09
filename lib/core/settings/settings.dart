import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum MotionPref { system, reduce, full }

/// Device-local preferences (theme, language, motion). Stored in the browser.
class SettingsController extends ChangeNotifier {
  SettingsController._(this._prefs, this.themeMode, this.langCode, this.motion);

  final SharedPreferences? _prefs;
  ThemeMode themeMode;
  String langCode;
  MotionPref motion;

  static Future<SettingsController> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      ThemeMode tm = ThemeMode.system;
      MotionPref mp = MotionPref.system;
      for (final v in ThemeMode.values) {
        if (v.name == p.getString('theme')) tm = v;
      }
      for (final v in MotionPref.values) {
        if (v.name == p.getString('motion')) mp = v;
      }
      final lang = p.getString('lang') == 'en' ? 'en' : 'ar';
      return SettingsController._(p, tm, lang, mp);
    } catch (_) {
      return SettingsController._(null, ThemeMode.system, 'ar', MotionPref.system);
    }
  }

  Locale get locale => Locale(langCode);

  void setTheme(ThemeMode m) {
    themeMode = m;
    _prefs?.setString('theme', m.name);
    notifyListeners();
  }

  void setLang(String l) {
    langCode = l;
    _prefs?.setString('lang', l);
    notifyListeners();
  }

  void setMotion(MotionPref m) {
    motion = m;
    _prefs?.setString('motion', m.name);
    notifyListeners();
  }
}

class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({super.key, required SettingsController controller, required super.child})
      : super(notifier: controller);

  static SettingsController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}

extension SettingsX on BuildContext {
  SettingsController get settings => SettingsScope.of(this);
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String ar, String en) => isAr ? ar : en;

  /// True when animations should be skipped (user override or OS preference).
  bool get reduceMotion {
    switch (settings.motion) {
      case MotionPref.reduce:
        return true;
      case MotionPref.full:
        return false;
      case MotionPref.system:
        return MediaQuery.maybeOf(this)?.disableAnimations ?? false;
    }
  }
}

/// A bilingual string.
class T {
  const T(this.ar, this.en);
  final String ar, en;
  String of(BuildContext c) => c.isAr ? ar : en;
}
