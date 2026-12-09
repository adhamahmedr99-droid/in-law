import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/settings/settings.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (details) => Material(
        color: Brand.deepNavy,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('حدث خطأ غير متوقع. أعد تحميل الصفحة.\nSomething went wrong. Reload the page.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Brand.ivory, fontFamily: AppTheme.body, height: 1.7)),
          ),
        ),
      );
  final settings = await SettingsController.load();
  final auth = AuthController();
  runApp(InLawApp(settings: settings, auth: auth));
  auth.init();
}
