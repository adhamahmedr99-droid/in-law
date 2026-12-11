import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/logo.dart';
import '../sections.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final narrow = MediaQuery.sizeOf(context).width < 760;
    final live = sections.where((s) => s.status == SectionStatus.live &&
        !{'dashboard', 'settings'}.contains(s.id)).toList();
    final planned = sections.where((s) => s.status == SectionStatus.notBuilt).toList();

    Widget hero = Container(
      width: double.infinity,
      padding: EdgeInsets.all(narrow ? 22 : 34),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF1B304B), Color(0xFF101C2D)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(color: Brand.deepNavy.withValues(alpha: 0.12), blurRadius: 28, offset: const Offset(0, 12)),
        ],
      ),
      child: narrow
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const LogoMark(size: 58, framed: false),
              const SizedBox(height: 20),
              _heroText(context, t),
              const SizedBox(height: 22),
              _heroActions(context),
            ])
          : Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _heroText(context, t),
                const SizedBox(height: 24),
                _heroActions(context),
              ])),
              const SizedBox(width: 28),
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  shape: BoxShape.circle,
                  border: Border.all(color: Brand.gold.withValues(alpha: 0.24)),
                ),
                child: const Center(child: LogoMark(size: 92, framed: false)),
              ),
            ]),
    );

    Widget sectionHeading(String title, String subtitle) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(subtitle, style: t.bodySmall),
          ]),
        );

    return PageFrame(
      title: context.tr('مساحة عملك القانونية', 'Your legal workspace'),
      subtitle: context.tr('كل أدواتك المهنية في مكان واحد، بتنظيم واضح وتجربة أبسط.',
          'Your professional tools in one place, with a clearer and simpler experience.'),
      children: [
        hero,
        sectionHeading(context.tr('استكشف المنصة', 'Explore the platform'),
            context.tr('انتقل مباشرة إلى القسم الذي تحتاجه.', 'Go straight to the area you need.')),
        ResponsiveGrid(
          minCell: 270,
          gap: 16,
          children: [
            for (final s in live)
              HoverCard(
                padding: const EdgeInsets.all(19),
                onTap: () => context.go(s.path),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: c.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(13)),
                      child: Icon(s.icon, color: c.goldText, size: 22),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_outward_rounded, size: 18, color: c.muted),
                  ]),
                  const SizedBox(height: 17),
                  Text(s.title.of(context), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text(s.summary.of(context), style: t.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                ]),
              ),
          ],
        ),
        sectionHeading(context.tr('قريباً على in law', 'Coming to in law'),
            context.tr('أقسام قيد التطوير، مع توضيح حالتها بدون عرض بيانات وهمية.',
                'Sections in development, clearly labeled without showing sample data.')),
        ResponsiveGrid(
          minCell: 300,
          gap: 14,
          children: [
            for (final s in planned)
              HoverCard(
                padding: const EdgeInsets.all(17),
                onTap: () => context.go(s.path),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(s.icon, size: 23, color: c.muted),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.title.of(context), style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(s.summary.of(context), style: t.bodySmall),
                    const SizedBox(height: 10),
                    StatusChip(label: context.tr('ضمن المرحلة ${s.phase}', 'Planned · Phase ${s.phase}')),
                  ])),
                ]),
              ),
          ],
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: c.border),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.verified_outlined, color: c.goldText),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('المحتوى القانوني الموثوق', 'Reliable legal content'), style: t.titleMedium),
              const SizedBox(height: 5),
              Text(context.tr(
                  'لن تُعرض معلومة قانونية باعتبارها موثقة إلا مع مصدر واضح وتاريخ نشر. الدقة والثقة أساس المنصة.',
                  'Legal information will only be presented as verified when it includes a clear source and publication date. Accuracy and trust come first.'),
                  style: t.bodyMedium),
            ])),
          ]),
        ),
      ],
    );
  }

  Widget _heroText(BuildContext context, TextTheme t) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Brand.gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Brand.gold.withValues(alpha: 0.32)),
            ),
            child: Text(context.tr('الشبكة المهنية للعقول القانونية', 'THE PROFESSIONAL NETWORK FOR LEGAL MINDS'),
                style: const TextStyle(color: Color(0xFFE2C99F), fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.45)),
          ),
          const SizedBox(height: 15),
          Text(context.tr('مستقبلك المهني،\nفي مساحة واحدة.', 'Your legal career,\nin one connected space.'),
              style: (MediaQuery.sizeOf(context).width < 760 ? t.headlineMedium : t.displaySmall)
                  ?.copyWith(color: Colors.white, height: 1.25, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Text(context.tr(
                'تواصل مع المجتمع القانوني، اكتشف الفرص المهنية، ونظّم أدوات عملك من واجهة واحدة.',
                'Connect with the legal community, discover career opportunities, and organize your professional tools from one interface.'),
                style: t.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.78))),
          ),
        ],
      );

  Widget _heroActions(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        FilledButton.icon(
          onPressed: () => context.go('/directory'),
          icon: const Icon(Icons.people_alt_outlined, size: 18),
          label: Text(context.tr('استكشف دليل المحامين', 'Explore the directory')),
          style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.deepNavy),
        ),
        OutlinedButton.icon(
          onPressed: () => context.go('/library'),
          icon: const Icon(Icons.menu_book_outlined, size: 18),
          label: Text(context.tr('المكتبة القانونية', 'Legal library')),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withValues(alpha: 0.32))),
        ),
      ]);
}
