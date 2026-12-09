import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

const papersUrl = 'https://adhamahmedr99-droid.github.io/lawyer-papers/';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  Future<void> _open() => launchUrl(Uri.parse(papersUrl), webOnlyWindowName: '_blank');

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return PageFrame(
      title: context.tr('المكتبة القانونية', 'Legal Library'),
      subtitle: context.tr('الأوراق القانونية وتتبع الأتعاب، تعمل الآن.', 'Legal papers and fee tracking, working now.'),
      children: [
        HoverCard(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.menu_book_outlined, color: c.goldText),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr('مكتبة أوراق المحامي', 'Lawyer Papers'), style: t.titleLarge)),
              StatusChip(label: context.tr('متاح', 'Live'), live: true),
            ]),
            const SizedBox(height: 12),
            Text(
                context.tr(
                    'الأوراق القانونية مع معاينة A4 والطباعة وحفظ PDF، وتبويب الأتعاب لمتابعة العملاء والمدفوع والمتأخر. تُفتح كصفحة مستقلة، وبياناتك المحفوظة على هذا الجهاز هي نفسها.',
                    'Legal papers with A4 preview, printing and PDF, plus the fees tab for clients, payments and overdue amounts. It opens as its own page, and your data saved on this device is the same.'),
                style: t.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _open,
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(context.tr('فتح المكتبة', 'Open the library')),
            ),
          ]),
        ),
        Text(
            context.tr('دمجها داخل التطبيق نفسه مخطط في المرحلة 4 مع حفظ حسابي آمن.',
                'Building it into this app, with saving to your account, is planned for Phase 4.'),
            style: t.bodySmall),
      ],
    );
  }
}
