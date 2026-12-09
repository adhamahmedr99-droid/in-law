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
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final byId = {for (final s in sections) s.id: s};
    final lib = byId['library']!;

    Widget hero = Container(
      padding: EdgeInsets.all(narrow ? 20 : 32),
      decoration: BoxDecoration(color: c.hero, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('الشبكة المهنية للعقول القانونية', 'The Professional Network for Legal Minds'),
                style: (narrow ? t.headlineMedium : t.displaySmall)?.copyWith(color: c.onHero)),
            const SizedBox(height: 10),
            Text(
                context.tr(
                    'إصدار مبكر. ما يعمل اليوم وما لم يُبنَ بعد مكتوب هنا بوضوح.',
                    'Early build. What works today and what is not built yet is stated plainly below.'),
                style: t.bodyLarge?.copyWith(color: c.onHero.withValues(alpha: 0.78))),
          ]),
        ),
        if (!narrow) ...[const SizedBox(width: 24), const LogoMark(size: 96, framed: false)],
      ]),
    );

    Widget actionCard(AppSection s, String body) => HoverCard(
          onTap: () => context.go(s.path),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(s.icon, color: c.goldText),
              const SizedBox(width: 10),
              Expanded(child: Text(s.title.of(context), style: t.titleMedium)),
              StatusChip(label: context.tr('متاح', 'Live'), live: true),
            ]),
            const SizedBox(height: 10),
            Text(body, style: t.bodyMedium),
          ]),
        );

    return PageFrame(
      title: context.tr('لوحة المتابعة', 'Dashboard'),
      subtitle: context.tr('بدون بيانات تجريبية. كل ما تراه حقيقي.', 'No sample data. Everything you see is real.'),
      children: [
        hero,
        Text(context.tr('يعمل الآن', 'Working now'), style: t.headlineSmall),
        ResponsiveGrid(minCell: 420, children: [
          actionCard(
              lib,
              context.tr('كل الأوراق القانونية المتاحة بمعاينة A4 وطباعة، وتبويب الأتعاب لمتابعة العملاء والمدفوع والمتأخر.',
                  'The full set of legal papers with A4 preview and printing, plus the fees tab for clients, payments and overdue amounts.')),
          actionCard(
              byId['settings']!,
              context.tr('المظهر الفاتح والداكن، العربية والإنجليزية، وتقليل الحركة.',
                  'Light and dark appearance, Arabic and English, and reduced motion.')),
        ]),
        Text(context.tr('حالة البناء', 'Build status'), style: t.headlineSmall),
        ResponsiveGrid(minCell: 300, children: [
          for (final s in sections.where((s) => s.status == SectionStatus.notBuilt))
            HoverCard(
              padding: const EdgeInsets.all(16),
              onTap: () => context.go(s.path),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(s.icon, size: 22, color: c.muted),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.title.of(context), style: t.titleSmall)),
                ]),
                const SizedBox(height: 10),
                StatusChip(label: context.tr('لم يُبنَ بعد · المرحلة ${s.phase}', 'Not built · Phase ${s.phase}')),
              ]),
            ),
        ]),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('المعلومة القانونية اليومية', 'Daily legal knowledge'), style: t.titleMedium),
            const SizedBox(height: 6),
            Text(
                context.tr(
                    'غير متاحة بعد. لن تُعرض إلا مواد لها مصدر مسمى وتاريخ نشر، ولن يُولَّد أي نص قانوني آلياً على أنه نص موثق.',
                    'Not available yet. Only items with a named source and a publication date will appear. No legal text will be machine-generated and presented as verified law.'),
                style: t.bodyMedium),
          ]),
        ),
      ],
    );
  }
}
