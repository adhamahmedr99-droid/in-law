import 'package:flutter/material.dart';
import '../../core/admin.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../admin/admin_page.dart';
import '../auth/auth_controller.dart';
import '../sections.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.settings;
    final c = context.c;
    final t = Theme.of(context).textTheme;

    Widget group(String title, String? hint, Widget control) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleMedium),
            if (hint != null) ...[const SizedBox(height: 4), Text(hint, style: t.bodySmall)],
            const SizedBox(height: 14),
            control,
          ]),
        );

    return PageFrame(
      title: context.tr('الإعدادات', 'Settings'),
      subtitle: context.tr('تُحفظ على هذا الجهاز فقط.', 'Saved on this device only.'),
      children: [
        group(
          context.tr('المظهر', 'Appearance'),
          null,
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(context.tr('تلقائي', 'System'))),
              ButtonSegment(value: ThemeMode.light, label: Text(context.tr('فاتح', 'Light'))),
              ButtonSegment(value: ThemeMode.dark, label: Text(context.tr('داكن', 'Dark'))),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setTheme(v.first),
          ),
        ),
        group(
          context.tr('اللغة والاتجاه', 'Language and direction'),
          context.tr('العربية من اليمين إلى اليسار، والإنجليزية من اليسار إلى اليمين.',
              'Arabic runs right to left, English left to right.'),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {s.langCode},
            onSelectionChanged: (v) => s.setLang(v.first),
          ),
        ),
        group(
          context.tr('الحركة', 'Motion'),
          context.tr('«تقليل الحركة» يوقف الانتقالات والتأثيرات.',
              '"Reduce" turns off transitions and effects.'),
          SegmentedButton<MotionPref>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: MotionPref.system, label: Text(context.tr('حسب الجهاز', 'Follow device'))),
              ButtonSegment(value: MotionPref.reduce, label: Text(context.tr('تقليل', 'Reduce'))),
              ButtonSegment(value: MotionPref.full, label: Text(context.tr('كاملة', 'Full'))),
            ],
            selected: {s.motion},
            onSelectionChanged: (v) => s.setMotion(v.first),
          ),
        ),
        group(
          context.tr('اختصارات لوحة المفاتيح', 'Keyboard shortcuts'),
          null,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < sections.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: c.surfaceAlt, borderRadius: BorderRadius.circular(6)),
                    child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('Alt + ${(i + 1) % 10}', style: t.labelMedium)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(sections[i].title.of(context), style: t.bodyMedium)),
                ]),
              ),
          ]),
        ),
        if (isAdminUid(context.auth.user?.uid))
          group(
            context.tr('الإدارة', 'Administration'),
            context.tr('مقصور على المشرف المحدد من جهة الخادم.',
                'Limited to the administrator set on the server.'),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminPage()),
                ),
                icon: const Icon(Icons.admin_panel_settings_outlined),
                label: Text(context.tr('لوحة الإدارة', 'Admin dashboard')),
              ),
            ),
          ),
        group(
          context.tr('عن هذا الإصدار', 'About this build'),
          null,
          Text(
            context.tr(
                'in law، الإصدار 0.1.0. إصدار مبكر. الحسابات وقاعدة البيانات مربوطة: المكتبة القانونية، العملاء والأتعاب، الأجندة، المجتمع، الرسائل، والوظائف. رفع الملفات والإشعارات والاشتراكات لم تُبنَ بعد.',
                'in law, version 0.1.0. Early build. Accounts and the database are connected: legal library, clients and fees, agenda, community, messages, careers. File uploads, notifications and subscriptions are not built yet.'),
            style: t.bodyMedium,
          ),
        ),
      ],
    );
  }
}
