import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import '../profile/avatar.dart';
import '../profile/profile_media.dart';

class DirectoryPage extends StatefulWidget {
  const DirectoryPage({super.key});
  @override
  State<DirectoryPage> createState() => _DirectoryPageState();
}

class _DirectoryPageState extends State<DirectoryPage> {
  Future<List<PublicProfile>>? _f;
  String q = '';
  String? _uid;
  // One read per member card, kept for the life of the page so rebuilding the
  // grid never re-fetches the same picture.
  final Map<String, Future<ProfileMedia?>> _media = {};

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final title = context.tr('دليل المحامين', 'Lawyers Directory');
    final t = Theme.of(context).textTheme;
    if (a.state != BackendState.ready || a.user == null) {
      return PageFrame(title: title, children: [
        HoverCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                a.state == BackendState.starting
                    ? context.tr('جارٍ الاتصال…', 'Connecting…')
                    : a.state == BackendState.failed
                        ? context.tr('تعذر الاتصال بالخدمة. أعد تحميل الصفحة.', 'Could not reach the service. Reload the page.')
                        : context.tr('الدليل متاح للمسجلين فقط. سجّل الدخول لتراه.', 'The directory is for signed-in members. Sign in to see it.'),
                style: t.bodyLarge),
            if (a.state == BackendState.ready) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: () => context.go('/profile'), child: Text(context.tr('تسجيل الدخول', 'Sign in'))),
            ],
          ]),
        ),
      ]);
    }
    if (_uid != a.user!.uid) {
      _uid = a.user!.uid;
      _f = a.listPublic();
    }
    return PageFrame(
      title: title,
      subtitle: context.tr('كل من نشر ملفه العام. التسجيل هنا إعلان ذاتي وليس توثيقاً.',
          'Everyone who published a public profile. Account type is self-declared, not verified.'),
      children: [
        TextField(
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: context.tr('ابحث بالاسم أو التخصص أو المحافظة', 'Search name, specialization or governorate')),
          onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
        ),
        FutureBuilder<List<PublicProfile>>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Column(children: [Skeleton(height: 80), SizedBox(height: 10), Skeleton(height: 80)]);
            }
            if (snap.hasError) {
              final msg = snap.error is AuthFailure ? (snap.error as AuthFailure).of(context.isAr) : context.tr('تعذر تحميل الدليل.', 'Could not load the directory.');
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(msg, style: t.bodyLarge),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: () => setState(() => _f = a.listPublic()), child: Text(context.tr('أعد المحاولة', 'Try again'))),
              ]);
            }
            final all = snap.data ?? [];
            final list = all.where((p) => q.isEmpty || '${p.displayName} ${p.specialization} ${p.governorate} ${p.headline}'.toLowerCase().contains(q)).toList();
            if (all.isEmpty) {
              return Text(context.tr('لم ينشر أحد ملفه العام بعد.', 'Nobody has published a public profile yet.'), style: t.bodyLarge);
            }
            if (list.isEmpty) return Text(context.tr('لا نتائج لهذا البحث.', 'No matches for that search.'), style: t.bodyLarge);
            return ResponsiveGrid(minCell: 320, children: [
              for (final p in list)
                HoverCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      FutureBuilder<ProfileMedia?>(
                        future: _media.putIfAbsent(p.uid, () => fetchProfileMedia(p.uid)),
                        builder: (context, msnap) => MemberAvatar(
                          name: p.displayName,
                          bytes: msnap.data?.photoBytes,
                          size: 44,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(p.displayName, style: t.titleMedium)),
                      StatusChip(label: p.accountType == AccountType.student ? context.tr('طالب حقوق', 'Law student') : context.tr('محامٍ', 'Lawyer')),
                    ]),
                    const SizedBox(height: 4),
                    Text(context.tr('غير موثّق', 'Not verified'), style: t.labelMedium?.copyWith(color: context.c.muted)),
                    if (p.headline.isNotEmpty) ...[const SizedBox(height: 8), Text(p.headline, style: t.bodyMedium)],
                    if (p.specialization.isNotEmpty || p.governorate.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text([p.specialization, p.governorate].where((e) => e.isNotEmpty).join(' · '), style: t.bodySmall),
                    ],
                    if (p.bio.isNotEmpty) ...[const SizedBox(height: 8), Text(p.bio, maxLines: 4, overflow: TextOverflow.ellipsis, style: t.bodySmall)],
                  ]),
                ),
            ]);
          },
        ),
      ],
    );
  }
}
