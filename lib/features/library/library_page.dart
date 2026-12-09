import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../workspace/agenda.dart';
import '../workspace/clients_tab.dart';
import '../workspace/papers_tab.dart';

const papersUrl = 'https://adhamahmedr99-droid.github.io/lawyer-papers/';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  int tab = 0;

  Future<void> _open() => launchUrl(Uri.parse(papersUrl), webOnlyWindowName: '_blank');

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return PageFrame(
      title: context.tr('المكتبة القانونية', 'Legal Library'),
      subtitle: context.tr('الأوراق القانونية وتتبع الأتعاب، تعمل الآن.', 'Legal papers and fee tracking, working now.'),
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(context.tr('العملاء والأتعاب', 'Clients and fees'))),
            ButtonSegment(value: 2, label: Text(context.tr('المهام والمواعيد', 'Tasks and calendar'))),
            ButtonSegment(value: 1, label: Text(context.tr('الأوراق القانونية', 'Legal papers'))),
            ButtonSegment(value: 3, label: Text(context.tr('الأداة القديمة', 'Old tool'))),
          ],
          selected: {tab},
          onSelectionChanged: (v) => setState(() => tab = v.first),
        ),
        if (tab == 0) const ClientsTab(),
        if (tab == 2) const AgendaTab(),
        if (tab == 1) const PapersTab(),
        if (tab == 3) HoverCard(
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
        if (tab == 3) Text(
            context.tr('دمج الأوراق الـ57 داخل التطبيق هو الخطوة التالية. العملاء والأتعاب أعلاه مدمجون فعلاً.',
                'Building the 57 papers into this app is the next step. Clients and fees above are already built in.'),
            style: t.bodySmall),
      ],
    );
  }
}
