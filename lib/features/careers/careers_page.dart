import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';

/// Legal careers: job posts from offices, and applications sent inside the app.
///
/// Stored at /jobPosts/{id} and /jobPosts/{id}/applications/{applicantUid}.
/// A CV file cannot be uploaded yet: there is no Cloud Storage, so an
/// application carries a written note and an optional link the applicant
/// already hosts. The app says that plainly instead of pretending.
class CareersPage extends StatefulWidget {
  const CareersPage({super.key});
  @override
  State<CareersPage> createState() => _CareersPageState();
}

class _CareersPageState extends State<CareersPage> {
  String? _err;

  Future<void> _newPost() async {
    final u = context.auth.user;
    if (u == null) return;
    final title = TextEditingController();
    final office = TextEditingController();
    final gov = TextEditingController();
    final desc = TextEditingController();
    String kind = 'full';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        final t = Theme.of(ctx).textTheme;
        Widget f(String label, TextEditingController c, {int lines = 1}) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: c,
                minLines: lines,
                maxLines: lines + 2,
                maxLength: 2000,
                decoration: InputDecoration(labelText: label, counterText: ''),
              ),
            );
        return AlertDialog(
          title: Text(ctx.tr('نشر وظيفة', 'Post a job')),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                f(ctx.tr('المسمى الوظيفي', 'Job title'), title),
                f(ctx.tr('المكتب أو جهة العمل', 'Office or employer'), office),
                f(ctx.tr('المحافظة', 'Governorate'), gov),
                Text(ctx.tr('نوع العمل', 'Work type'), style: t.bodySmall),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  for (final e in const [['full', 'دوام كامل', 'Full time'], ['part', 'دوام جزئي', 'Part time'], ['training', 'تدريب', 'Training']])
                    ChoiceChip(
                      label: Text(ctx.tr(e[1], e[2])),
                      selected: kind == e[0],
                      onSelected: (_) => setLocal(() => kind = e[0]),
                    ),
                ]),
                const SizedBox(height: 10),
                f(ctx.tr('تفاصيل الوظيفة', 'Job details'), desc, lines: 4),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
            FilledButton(
                onPressed: () {
                  if (title.text.trim().isEmpty || desc.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text(ctx.tr('نشر', 'Post'))),
          ],
        );
      }),
    );
    if (ok != true || !mounted) return;
    try {
      await FirebaseFirestore.instance.collection('jobPosts').add({
        'authorUid': u.uid,
        'officeName': office.text.trim(),
        'title': title.text.trim(),
        'governorate': gov.text.trim(),
        'kind': kind,
        'description': desc.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (mounted) setState(() => _err = context.tr('لم تُنشر الوظيفة. رفض الخادم الطلب.', 'The job was not posted. The server refused.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final signedIn = context.auth.user != null;
    return PageFrame(
      title: context.tr('الوظائف والمسارات المهنية', 'Legal Careers'),
      subtitle: context.tr('وظائف وتدريب في المهنة القانونية، والتقديم من داخل المنصة.',
          'Jobs and training in the legal profession, applied for inside the platform.'),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: context.c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: context.c.border)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, size: 18, color: context.c.goldText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  context.tr(
                      'رفع السيرة الذاتية كملف غير متاح بعد (يحتاج Cloud Storage على خطة Blaze). التقديم الآن برسالة مكتوبة ورابط لسيرتك إن كان لديك، ويراه صاحب الوظيفة وحده.',
                      'Uploading a CV file is not available yet (it needs Cloud Storage on the Blaze plan). For now an application is a written note and a link to your CV if you have one, visible only to the job poster.'),
                  style: t.bodySmall),
            ),
          ]),
        ),
        if (!signedIn)
          Text(context.tr('سجّل الدخول لتصفح الوظائف والتقديم.', 'Sign in to browse jobs and apply.'), style: t.bodyMedium)
        else
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
                onPressed: _newPost,
                icon: const Icon(Icons.add_business_outlined, size: 18),
                label: Text(context.tr('نشر وظيفة', 'Post a job'))),
          ),
        if (_err != null) Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (signedIn)
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('jobPosts').orderBy('createdAt', descending: true).limit(50).snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(context.tr('تعذّرت قراءة الوظائف. تحقّق من الاتصال أو من نشر القواعد.',
                    'Could not read the jobs. Check the connection or that the rules are deployed.'),
                    style: t.bodyMedium);
              }
              if (!snap.hasData) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return Text(context.tr('لا وظائف منشورة بعد.', 'No jobs posted yet.'), style: t.bodyMedium);
              }
              return Column(children: [for (final d in docs) _JobCard(postId: d.id, data: d.data())]);
            },
          ),
      ],
    );
  }
}

class _JobCard extends StatefulWidget {
  const _JobCard({required this.postId, required this.data});
  final String postId;
  final Map<String, dynamic> data;
  @override
  State<_JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<_JobCard> {
  String? _msg;
  bool _showApps = false;

  CollectionReference<Map<String, dynamic>> get _apps =>
      FirebaseFirestore.instance.collection('jobPosts').doc(widget.postId).collection('applications');

  Future<void> _apply() async {
    final u = context.auth.user;
    if (u == null) return;
    final note = TextEditingController();
    final link = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('التقديم على الوظيفة', 'Apply for this job')),
        content: SizedBox(
          width: 480,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: note,
              minLines: 3,
              maxLines: 6,
              maxLength: 2000,
              decoration: InputDecoration(
                  labelText: ctx.tr('رسالة قصيرة عن خبرتك', 'A short note about your experience'), counterText: ''),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: link,
              maxLength: 300,
              decoration: InputDecoration(
                  labelText: ctx.tr('رابط سيرتك الذاتية (اختياري)', 'Link to your CV (optional)'), counterText: ''),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
          FilledButton(
              onPressed: () => note.text.trim().isEmpty ? null : Navigator.pop(ctx, true),
              child: Text(ctx.tr('إرسال التقديم', 'Send application'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final name = (context.auth.account?.displayName ?? context.auth.published?.displayName) ?? u.email ?? '';
      await _apps.doc(u.uid).set({
        'applicantUid': u.uid,
        'applicantName': name,
        'note': note.text.trim(),
        'cvLink': link.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => _msg = context.tr('أُرسل تقديمك. يراه صاحب الوظيفة فقط.', 'Your application was sent. Only the poster can read it.'));
    } catch (_) {
      if (mounted) setState(() => _msg = context.tr('لم يُرسل التقديم. رفض الخادم الطلب.', 'The application was not sent. The server refused.'));
    }
  }

  Future<void> _withdraw() async {
    final u = context.auth.user;
    if (u == null) return;
    try {
      await _apps.doc(u.uid).delete();
      if (mounted) setState(() => _msg = context.tr('سُحب تقديمك.', 'Your application was withdrawn.'));
    } catch (_) {
      if (mounted) setState(() => _msg = context.tr('لم يُسحب التقديم.', 'The application was not withdrawn.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final m = widget.data;
    final me = context.auth.user?.uid;
    final mine = me != null && m['authorUid'] == me;
    final kindLabel = switch ('${m['kind']}') {
      'part' => context.tr('دوام جزئي', 'Part time'),
      'training' => context.tr('تدريب', 'Training'),
      _ => context.tr('دوام كامل', 'Full time'),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${m['title'] ?? ''}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(6), border: Border.all(color: c.border)),
            child: Text(kindLabel, style: t.bodySmall),
          ),
        ]),
        const SizedBox(height: 2),
        Text(['${m['officeName'] ?? ''}', '${m['governorate'] ?? ''}'].where((e) => e.isNotEmpty).join(' — '),
            style: t.bodySmall?.copyWith(color: c.muted)),
        const SizedBox(height: 8),
        Text('${m['description'] ?? ''}', style: t.bodyMedium),
        const SizedBox(height: 8),
        if (mine)
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('وظيفتك', 'Your job post'), style: t.bodySmall?.copyWith(color: c.goldText, fontWeight: FontWeight.w600)),
            TextButton(
                onPressed: () => setState(() => _showApps = !_showApps),
                child: Text(_showApps
                    ? context.tr('إخفاء المتقدمين', 'Hide applicants')
                    : context.tr('المتقدمون', 'Applicants'))),
            if (_showApps)
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _apps.snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Text(context.tr('تعذّرت قراءة المتقدمين.', 'Could not read the applicants.'), style: t.bodySmall);
                  }
                  final docs = snap.data?.docs ?? const [];
                  if (docs.isEmpty) {
                    return Text(context.tr('لا متقدمين بعد.', 'No applicants yet.'), style: t.bodySmall);
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final d in docs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: c.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.border)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${d.data()['applicantName'] ?? ''}', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                          Text('${d.data()['note'] ?? ''}', style: t.bodyMedium),
                          if ('${d.data()['cvLink'] ?? ''}'.isNotEmpty)
                            Text('${d.data()['cvLink']}', style: t.bodySmall?.copyWith(color: c.goldText)),
                        ]),
                      ),
                  ]);
                },
              ),
          ])
        else
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: me == null ? null : _apps.doc(me).snapshots(),
            builder: (context, snap) {
              final applied = snap.data?.exists ?? false;
              return Row(children: [
                if (applied) ...[
                  Text(context.tr('قدّمت على هذه الوظيفة', 'You applied'), style: t.bodySmall?.copyWith(color: c.goldText)),
                  const SizedBox(width: 8),
                  TextButton(onPressed: _withdraw, child: Text(context.tr('سحب التقديم', 'Withdraw'))),
                ] else
                  FilledButton(onPressed: _apply, child: Text(context.tr('تقديم', 'Apply'))),
              ]);
            },
          ),
        if (_msg != null) Text(_msg!, style: t.bodySmall?.copyWith(color: c.goldText)),
      ]),
    );
  }
}
