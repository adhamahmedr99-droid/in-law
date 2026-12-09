import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/admin.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';

/// Administration and analytics for the allowlisted administrator.
///
/// The gate is in firestore.rules: only a uid listed there can read the
/// collection-level data this page shows. The client list in core/admin.dart
/// only decides whether the entry is visible.
///
/// Everything here is a live read over the current data. There is no
/// server-side analytics and no history of past days kept anywhere: the
/// numbers are counted in the browser from documents the administrator is
/// allowed to read.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _Counts {
  int members = 0;
  int lawyers = 0;
  int students = 0;
  int profiles = 0;
  int posts = 0;
  int postsWeek = 0;
  int room = 0;
  int roomWeek = 0;
  int jobs = 0;
  int jobsWeek = 0;
  Map<String, int> byGovernorate = {};
  List<QueryDocumentSnapshot<Map<String, dynamic>>> reports = [];
  final List<String> errors = [];
}

class _AdminPageState extends State<AdminPage> {
  bool _loading = true;
  _Counts _c = _Counts();

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime? _when(Object? v) => v is Timestamp ? v.toDate() : null;

  bool _inWeek(Object? v) {
    final d = _when(v);
    if (d == null) return false;
    return d.isAfter(DateTime.now().subtract(const Duration(days: 7)));
  }

  Future<void> _load() async {
    final db = FirebaseFirestore.instance;
    final c = _Counts();
    Future<void> step(String name, Future<void> Function() body) async {
      try {
        await body();
      } on FirebaseException catch (e) {
        c.errors.add('$name: ${e.code}');
      }
    }

    await step('members', () async {
      final snap = await db.collection('users').get();
      c.members = snap.docs.length;
      for (final d in snap.docs) {
        final t = (d.data()['accountType'] ?? '').toString();
        if (t == 'student') {
          c.students++;
        } else {
          c.lawyers++;
        }
      }
    });

    await step('published profiles', () async {
      final snap = await db.collection('publicProfiles').get();
      c.profiles = snap.docs.length;
      final g = <String, int>{};
      for (final d in snap.docs) {
        final gov = (d.data()['governorate'] ?? '').toString().trim();
        if (gov.isEmpty) continue;
        g[gov] = (g[gov] ?? 0) + 1;
      }
      final sorted = g.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      c.byGovernorate = {for (final e in sorted.take(6)) e.key: e.value};
    });

    await step('community posts', () async {
      final snap = await db.collection('communityPosts').get();
      c.posts = snap.docs.length;
      c.postsWeek = snap.docs.where((d) => _inWeek(d.data()['createdAt'])).length;
    });

    await step('shared room', () async {
      final snap = await db.collection('communityChat').get();
      c.room = snap.docs.length;
      c.roomWeek = snap.docs.where((d) => _inWeek(d.data()['createdAt'])).length;
    });

    await step('job posts', () async {
      final snap = await db.collection('jobPosts').get();
      c.jobs = snap.docs.length;
      c.jobsWeek = snap.docs.where((d) => _inWeek(d.data()['createdAt'])).length;
    });

    await step('reports', () async {
      final snap = await db
          .collection('reports')
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get();
      c.reports = snap.docs;
    });

    if (!mounted) return;
    setState(() {
      _c = c;
      _loading = false;
    });
  }

  Future<void> _markReviewed(DocumentReference<Map<String, dynamic>> ref) async {
    final me = context.auth.user;
    try {
      await ref.update({
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': me?.uid ?? '',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('تم تسجيل المراجعة.', 'Marked as reviewed.'))),
      );
      await _load();
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('تعذّر الحفظ: ${e.code}', 'Could not save: ${e.code}'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final me = context.auth.user;

    Widget card(String title, Widget body, {String? note}) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleMedium),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(note, style: t.bodySmall?.copyWith(color: c.muted)),
            ],
            const SizedBox(height: 12),
            body,
          ]),
        );

    Widget stat(String label, String value, {String? sub}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(label, style: t.bodyMedium)),
            Text(value, style: t.titleMedium?.copyWith(color: c.goldText)),
            if (sub != null) ...[
              const SizedBox(width: 8),
              Text(sub, style: t.bodySmall?.copyWith(color: c.muted)),
            ],
          ]),
        );

    if (!isAdminUid(me?.uid)) {
      return PageFrame(
        title: context.tr('الإدارة', 'Administration'),
        subtitle: context.tr('هذه الصفحة للمشرف فقط.', 'This page is for the administrator only.'),
        children: [
          card(
            context.tr('لا صلاحية', 'No access'),
            Text(
              context.tr(
                'حسابك ليس في قائمة المشرفين. القائمة تُضبط من جهة الخادم فقط ولا يمكن تعديلها من التطبيق.',
                'Your account is not on the administrator list. That list is set on the server only and cannot be changed from the app.',
              ),
              style: t.bodyMedium,
            ),
          ),
        ],
      );
    }

    if (_loading) {
      return PageFrame(
        title: context.tr('الإدارة', 'Administration'),
        children: const [
          Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())),
        ],
      );
    }

    final k = _c;
    return PageFrame(
      title: context.tr('الإدارة', 'Administration'),
      subtitle: context.tr('أرقام مباشرة من البيانات الحالية، تُحسب في المتصفح.',
          'Live numbers counted in the browser from the current data.'),
      children: [
        if (k.errors.isNotEmpty)
          card(
            context.tr('ما تعذّرت قراءته', 'What could not be read'),
            Text(k.errors.join('\n'), style: t.bodySmall?.copyWith(color: c.muted)),
            note: context.tr('هذه المجموعات محجوبة عن حسابك بقواعد Firestore.',
                'These collections are refused to your account by the Firestore rules.'),
          ),
        card(
          context.tr('الأعضاء', 'Members'),
          Column(children: [
            stat(context.tr('إجمالي الحسابات', 'Accounts'), '${k.members}'),
            stat(context.tr('محامون', 'Lawyers'), '${k.lawyers}'),
            stat(context.tr('طلاب', 'Students'), '${k.students}'),
            stat(context.tr('ملفات منشورة', 'Published profiles'), '${k.profiles}'),
          ]),
          note: context.tr('الملف المنشور يظهر بعد ضغط «نشر» فقط.',
              'A profile is published only after the member presses Publish.'),
        ),
        card(
          context.tr('المنشورات', 'Posts'),
          Column(children: [
            stat(context.tr('منشورات المجتمع', 'Community posts'), '${k.posts}', sub: '${k.postsWeek} / 7d'),
            stat(context.tr('رسائل الغرفة المشتركة', 'Shared room messages'), '${k.room}', sub: '${k.roomWeek} / 7d'),
            stat(context.tr('إعلانات الوظائف', 'Job posts'), '${k.jobs}', sub: '${k.jobsWeek} / 7d'),
          ]),
          note: context.tr('«7d» عدد ما أُضيف في آخر سبعة أيام. لا يوجد سجل تاريخي محفوظ.',
              '"7d" is how much was added in the last seven days. No history is stored.'),
        ),
        if (k.byGovernorate.isNotEmpty)
          card(
            context.tr('المحافظات', 'Governorates'),
            Column(children: [
              for (final e in k.byGovernorate.entries) stat(e.key, '${e.value}'),
            ]),
            note: context.tr('من الملفات المنشورة فقط.', 'From published profiles only.'),
          ),
        card(
          context.tr('البلاغات', 'Reports'),
          k.reports.isEmpty
              ? Text(context.tr('لا بلاغات.', 'No reports.'), style: t.bodyMedium)
              : Column(children: [
                  for (final d in k.reports) _reportRow(d, t),
                ]),
          note: context.tr('المراجعة يدوية. لا يوجد فحص آلي للمحتوى.',
              'Review is manual. There is no automatic content check.'),
        ),
        card(
          context.tr('ما لم يُبنَ بعد', 'Not built yet'),
          Text(
            context.tr(
              'رفع السير الذاتية، الإشعارات الفورية، الفحص الآلي للمحتوى، والاشتراكات والشارة — كلها تحتاج خطة مدفوعة في Firebase ولم تُبنَ. الأرقام أعلاه لا تُحفظ تاريخياً ولا تُرسل إلى أي خدمة تحليلات.',
              'CV uploads, push notifications, automatic content checks, and subscriptions and the badge all need a paid Firebase plan and are not built. The numbers above are not stored as history and are not sent to any analytics service.',
            ),
            style: t.bodyMedium,
          ),
        ),
      ],
    );
  }

  Widget _reportRow(QueryDocumentSnapshot<Map<String, dynamic>> d, TextTheme t) {
    final c = context.c;
    final data = d.data();
    final at = _when(data['createdAt']);
    final reviewed = data['reviewedAt'] != null;
    final stamp = at == null
        ? ''
        : '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          StatusChip(label: (data['kind'] ?? '?').toString(), live: !reviewed),
          const SizedBox(width: 8),
          Expanded(child: Text(stamp, style: t.bodySmall?.copyWith(color: c.muted))),
          if (!reviewed)
            TextButton(
              onPressed: () => _markReviewed(d.reference),
              child: Text(context.tr('تمت المراجعة', 'Mark reviewed')),
            )
          else
            Text(context.tr('روجِع', 'Reviewed'), style: t.bodySmall?.copyWith(color: c.muted)),
        ]),
        Text((data['reason'] ?? '').toString(), style: t.bodyMedium),
        const SizedBox(height: 4),
        Text((data['targetPath'] ?? '').toString(), style: t.bodySmall?.copyWith(color: c.muted)),
      ]),
    );
  }
}
