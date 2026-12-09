import 'package:flutter/material.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../sections.dart';

/// Honest page for a section that is not built yet.
class StatusPage extends StatelessWidget {
  const StatusPage({super.key, required this.section});
  final AppSection section;

  void _showNeeds(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.tr('إغلاق', 'Close'),
      barrierColor: Colors.black54,
      transitionDuration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) {
        final c = ctx.c;
        final t = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ctx.tr('ما يلزم لتشغيل هذا القسم', 'What is needed to turn this on'),
                          style: t.headlineSmall),
                      const SizedBox(height: 14),
                      for (final n in section.needs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(Icons.check_box_outline_blank, size: 20, color: c.goldText),
                            const SizedBox(width: 10),
                            Expanded(child: Text(n.of(ctx), style: t.bodyMedium)),
                          ]),
                        ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(), child: Text(ctx.tr('حسناً', 'Close'))),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curved), child: child),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return PageFrame(
      title: section.title.of(context),
      subtitle: section.summary.of(context),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(section.icon, color: c.goldText, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(context.tr('هذا القسم لم يُبنَ بعد', 'This section is not built yet'),
                      style: t.titleMedium),
                  StatusChip(label: context.tr('المرحلة ${section.phase}', 'Phase ${section.phase}')),
                ]),
                const SizedBox(height: 6),
                Text(
                    context.tr('لا توجد هنا بيانات ولا وظائف تعمل بعد. تُضاف حين يُربط الخادم وتُختبر الصلاحيات.',
                        'Nothing here works yet and there is no sample data. It is added once the backend is connected and permissions are tested.'),
                    style: t.bodyMedium),
              ]),
            ),
          ]),
        ),
        Text(context.tr('ما سيقدمه', 'What it will do'), style: t.headlineSmall),
        ResponsiveGrid(minCell: 460, children: [
          for (final p in section.planned)
            HoverCard(
              padding: const EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.subdirectory_arrow_left, size: 18, color: c.muted),
                const SizedBox(width: 10),
                Expanded(child: Text(p.of(context), style: t.bodyMedium)),
              ]),
            ),
        ]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: () => _showNeeds(context),
            icon: const Icon(Icons.checklist, size: 18),
            label: Text(context.tr('ما يلزم لتشغيله', 'What it needs')),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.text,
              side: BorderSide(color: c.gold),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
