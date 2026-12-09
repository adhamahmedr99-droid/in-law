import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/settings/settings.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/logo.dart';
import '../features/auth/auth_controller.dart';
import '../features/careers/careers_page.dart';
import '../features/community/community_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/directory/directory_page.dart';
import '../features/profile/profile_page.dart';
import '../features/library/library_page.dart';
import '../features/messages/messages_page.dart';
import '../features/sections.dart';
import '../features/settings/settings_page.dart';
import '../features/shell/app_shell.dart';
import '../features/status/status_page.dart';

class InLawApp extends StatefulWidget {
  const InLawApp({super.key, required this.settings, required this.auth});
  final SettingsController settings;
  final AuthController auth;

  @override
  State<InLawApp> createState() => _InLawAppState();
}

class _InLawAppState extends State<InLawApp> {
  late final GoRouter _router = _buildRouter();

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: widget.auth,
      child: SettingsScope(
      controller: widget.settings,
      child: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) => MaterialApp.router(
          title: 'in law',
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.settings.themeMode,
          locale: widget.settings.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    ));
  }

  Widget _page(AppSection s) {
    switch (s.id) {
      case 'dashboard':
        return const DashboardPage();
      case 'library':
        return const LibraryPage();
      case 'profile':
        return const ProfilePage();
      case 'directory':
        return const DirectoryPage();
      case 'settings':
        return const SettingsPage();
      case 'community':
        return const CommunityPage();
      case 'messages':
        return const MessagesPage();
      case 'careers':
        return const CareersPage();
      default:
        return StatusPage(section: s);
    }
  }

  GoRouter _buildRouter() {
    return GoRouter(
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
          routes: [
            for (final s in sections)
              GoRoute(
                path: s.path,
                pageBuilder: (context, state) {
                  final reduce = context.reduceMotion;
                  return CustomTransitionPage<void>(
                    key: state.pageKey,
                    child: _page(s),
                    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 260),
                    reverseTransitionDuration: Duration.zero,
                    transitionsBuilder: (context, anim, _, child) {
                      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
                      return FadeTransition(
                        opacity: curved,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(curved),
                          child: child,
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const LogoMark(size: 56),
              const SizedBox(height: 16),
              Text(context.tr('هذه الصفحة غير موجودة', 'This page does not exist'),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: () => context.go('/'), child: Text(context.tr('العودة للرئيسية', 'Back to dashboard'))),
            ]),
          ),
        ),
      ),
    );
  }
}
