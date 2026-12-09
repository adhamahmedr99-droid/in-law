import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import 'papers_frame.dart';

const papersUrl = 'https://adhamahmedr99-droid.github.io/lawyer-papers/';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  Future<void> _openTab() => launchUrl(Uri.parse(papersUrl), webOnlyWindowName: '_blank');

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(narrow ? 12 : 24, 12, narrow ? 12 : 24, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('الأوراق القانونية وتتبع الأتعاب. تعمل كما هي، ببياناتك المحفوظة على هذا الجهاز.',
                      'Legal papers and fee tracking. Works as before, with your data saved on this device.'),
                  style: t.bodySmall,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _openTab,
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(context.tr('فتح في تبويب', 'Open in tab')),
                style: TextButton.styleFrom(foregroundColor: c.goldText),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: EdgeInsets.fromLTRB(narrow ? 0 : 24, 0, narrow ? 0 : 24, narrow ? 0 : 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(narrow ? 0 : 14),
              border: Border.all(color: c.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: PapersFrame(
              url: papersUrl,
              loading: Container(
                color: c.surface,
                padding: const EdgeInsets.all(24),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 220, height: 24),
                    SizedBox(height: 16),
                    Skeleton(height: 56),
                    SizedBox(height: 12),
                    Skeleton(height: 56),
                    SizedBox(height: 12),
                    Skeleton(height: 56),
                  ],
                ),
              ),
              error: Container(
                color: c.surface,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 36, color: c.muted),
                    const SizedBox(height: 12),
                    Text(context.tr('تعذر تحميل المكتبة هنا. تحقق من الاتصال أو افتحها في تبويب مستقل.',
                        'The library could not load here. Check your connection or open it in its own tab.'),
                        textAlign: TextAlign.center, style: t.bodyMedium),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _openTab, child: Text(context.tr('فتح في تبويب', 'Open in tab'))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
