import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/settings/settings.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'local_store.dart';
import 'paper_frame.dart';
import 'papers_render.dart';

String _arabicDate(DateTime d) {
  const m = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

/// The 57 legal papers, with the office header, A4 preview and print.
/// Office details and drafts are private: /users/{uid}/office/main and /users/{uid}/drafts/{paperId}.
class PapersTab extends StatefulWidget {
  const PapersTab({super.key});
  @override
  State<PapersTab> createState() => _PapersTabState();
}

class _PapersTabState extends State<PapersTab> {
  List<Map<String, dynamic>>? papers;
  Object? loadError;
  Map<String, dynamic>? cur;
  Map<String, String> draft = {};
  Map<String, String> office = {};
    String? uid;
  String? msg;
  bool msgErr = false;

  DocumentReference<Map<String, dynamic>> get _userDoc => FirebaseFirestore.instance.collection('users').doc(uid);

  @override
  void initState() {
    super.initState();
    loadPapers().then((p) {
      if (!mounted) return;
      setState(() {
        papers = p;
        _open(p.first);
      });
    }).catchError((e) {
      if (mounted) setState(() => loadError = e);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final u = context.auth.user?.uid;
    if (u != uid) {
      uid = u;
      _loadOffice();
    }
  }

  void _say(String m, {bool err = false}) => setState(() {
        msg = m;
        msgErr = err;
      });

  Map<String, String> _defaultOffice() => {'dateText': _arabicDate(DateTime.now()), 'place': '', 'grade': 'محامي', 'gradeText': 'المحامي'};

  Future<void> _loadOffice() async {
    office = _defaultOffice();
    if (uid == null) {
      _rerender();
      return;
    }
    try {
      final d = await _userDoc.collection('office').doc('main').get();
      if (d.exists) {
        for (final e in d.data()!.entries) {
          office[e.key] = '${e.value}';
        }
      }
    } catch (_) {
      if (mounted) _say(context.tr('تعذّر تحميل بيانات مكتبك.', 'Could not load your office details.'), err: true);
    }
    if (mounted) _rerender();
  }

  Future<void> _open(Map<String, dynamic> t) async {
    cur = t;
    draft = {};
    _rerender();
    if (uid == null) return;
    try {
      final d = await _userDoc.collection('drafts').doc('${t['id']}').get();
      if (d.exists && cur == t) {
        draft = {for (final e in d.data()!.entries) e.key: '${e.value}'};
        if (mounted) setState(() {});
        _rerender();
      }
    } catch (_) {}
  }

  void _rerender() {
    if (cur == null) return;
    if (mounted) setState(() {});
  }


  Future<void> _saveDraft() async {
    if (uid == null) return _say(context.tr('سجّل الدخول لحفظ المسودة.', 'Sign in to save the draft.'), err: true);
    try {
      await _userDoc.collection('drafts').doc('${cur!['id']}').set({...draft, 'updatedAt': DateTime.now().toIso8601String()});
      _say(context.tr('حُفظت المسودة في حسابك.', 'Draft saved to your account.'));
    } catch (_) {
      _say(context.tr('لم تُحفظ المسودة. رفض الخادم الطلب.', 'The draft was not saved. The server refused.'), err: true);
    }
  }

  Future<void> _saveOffice() async {
    if (uid == null) return _say(context.tr('سجّل الدخول لحفظ بيانات المكتب.', 'Sign in to save office details.'), err: true);
    try {
      await _userDoc.collection('office').doc('main').set(office);
      _say(context.tr('حُفظت بيانات المكتب. تظهر في كل الأوراق.', 'Office details saved. They appear on every paper.'));
    } catch (_) {
      _say(context.tr('لم تُحفظ بيانات المكتب. رفض الخادم الطلب.', 'Office details were not saved. The server refused.'), err: true);
    }
  }

  Future<void> _importOld() async {
    final raw = readLocal('lawyer-library-v1');
    if (raw == null) {
      return _say(
          context.tr('لا توجد بيانات من الأداة القديمة على هذا المتصفح. افتحها من هنا على نفس الجهاز الذي استخدمتها عليه.',
              'No data from the old tool in this browser. Open this on the same device and browser where you used it.'),
          err: true);
    }
    Map<String, dynamic> s;
    try {
      s = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return _say(context.tr('بيانات الأداة القديمة غير قابلة للقراءة. لم يُكتب شيء.', 'The old tool data is unreadable. Nothing was written.'), err: true);
    }
    final off = (s['office'] is Map) ? Map<String, dynamic>.from(s['office'] as Map) : <String, dynamic>{};
    final drafts = (s['drafts'] is Map) ? Map<String, dynamic>.from(s['drafts'] as Map) : <String, dynamic>{};
    final nd = drafts.values.where((e) => e is Map && e.isNotEmpty).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('معاينة الاستيراد', 'Import preview')),
        content: Text(ctx.tr(
            'بيانات مكتب: ${off.length} حقلاً\nمسودات أوراق: $nd\nيحل هذا محل بيانات مكتبك ومسوداتك المحفوظة هنا لنفس الأوراق. لن يُكتب شيء قبل ضغطك على «استيراد».',
            'Office fields: ${off.length}\nPaper drafts: $nd\nThis replaces your saved office details and drafts for the same papers. Nothing is written until you press Import.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('استيراد', 'Import'))),
        ],
      ),
    );
    if (ok != true || uid == null) {
      if (ok == true) _say(context.tr('سجّل الدخول أولاً.', 'Sign in first.'), err: true);
      return;
    }
    try {
      final b = FirebaseFirestore.instance.batch();
      final o = {for (final e in off.entries) e.key: '${e.value}'};
      if (o.isNotEmpty) b.set(_userDoc.collection('office').doc('main'), o);
      for (final e in drafts.entries) {
        if (e.value is Map && (e.value as Map).isNotEmpty) {
          b.set(_userDoc.collection('drafts').doc(e.key), {for (final f in (e.value as Map).entries) '${f.key}': '${f.value}'});
        }
      }
      await b.commit();
      _say(context.tr('تم الاستيراد.', 'Imported.'));
      await _loadOffice();
      if (cur != null) await _open(cur!);
    } catch (_) {
      _say(context.tr('رفض الخادم الاستيراد. لم يُحفظ شيء بالكامل.', 'The server refused the import. Nothing was fully saved.'), err: true);
    }
  }

  Widget _input(String label, String value, void Function(String) on, {int lines = 1, Key? key}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          key: key,
          initialValue: value,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 4,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
          onChanged: (v) {
            on(v);
            },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final err = Theme.of(context).colorScheme.error;
    if (loadError != null) {
      return Text(context.tr('تعذّر تحميل الأوراق.', 'Could not load the papers.'), style: t.bodyMedium?.copyWith(color: err));
    }
    if (papers == null || cur == null) return const Skeleton(height: 160);
    final tpl = cur!;
    final cats = categoryOrder.where((c) => papers!.any((p) => p['category'] == c)).toList();
    final inCat = papers!.where((p) => p['category'] == tpl['category']).toList();
    // Defaults with their placeholders already substituted, so the editor
    // shows the real text ("مطالبة بمبلغ 250,000") and never {{amount}}.
    final pv = paperValues(tpl, draft, office);
    List<Map<String, dynamic>> l(Object? v) => v is List ? [for (final e in v) Map<String, dynamic>.from(e as Map)] : [];

    Widget form = HoverCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: DropdownButtonFormField<String>(
            initialValue: '${tpl['category']}',
            isExpanded: true,
            decoration: InputDecoration(labelText: context.tr('القسم', 'Category'), border: const OutlineInputBorder(), isDense: true),
            items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (c) {
              if (c != null) _open(papers!.firstWhere((p) => p['category'] == c));
            },
          )),
        ]),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: ValueKey('tpl-${tpl['category']}'),
          initialValue: '${tpl['id']}',
          isExpanded: true,
          decoration: InputDecoration(labelText: context.tr('الورقة', 'Paper'), border: const OutlineInputBorder(), isDense: true),
          items: [for (final p in inCat) DropdownMenuItem(value: '${p['id']}', child: Text('${p['label']}', overflow: TextOverflow.ellipsis))],
          onChanged: (id) {
            if (id != null) _open(papers!.firstWhere((p) => p['id'] == id));
          },
        ),
        const SizedBox(height: 10),
        Text('${tpl['hint'] ?? ''}', style: t.bodySmall),
        const SizedBox(height: 6),
        Text(context.tr('درجة الثقة في الصياغة: ${tpl['confidenceLabel'] ?? 'متوسطة'}', 'Drafting confidence: ${tpl['confidenceLabel'] ?? 'medium'} (as rated in the original tool)'),
            style: t.titleSmall),
        if (tpl['confidenceNote'] != null) Text('${tpl['confidenceNote']}', style: t.bodySmall),
        const SizedBox(height: 4),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(context.tr('بيانات المكتب (تتكرر في كل الأوراق)', 'Office details (repeated on every paper)'), style: t.titleSmall),
          children: [
            const SizedBox(height: 6),
            for (final f in [
              ['officeName', context.tr('اسم المكتب', 'Office name')],
              ['lawyerName', context.tr('اسم المحامي', 'Lawyer name')],
              ['gradeText', context.tr('الصفة كما تُطبع', 'Title as printed')],
              ['syndNo', context.tr('رقم القيد بالنقابة', 'Bar registration no.')],
              ['syndName', context.tr('النقابة الفرعية', 'Sub-syndicate')],
              ['officeAddr', context.tr('عنوان المكتب والتليفون', 'Office address and phone')],
              ['place', context.tr('مكان التحرير', 'Place')],
              ['dateText', context.tr('التاريخ', 'Date')],
            ])
              _input(f[1], office[f[0]] ?? '', (v) => office[f[0]] = v, key: ValueKey('o-${f[0]}-${office.hashCode}-$uid')),
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(onPressed: _saveOffice, child: Text(context.tr('حفظ بيانات المكتب', 'Save office details')))),
            const SizedBox(height: 8),
          ],
        ),
        if (l(tpl['fields']).any((f) => f['group'] == 'head')) ...[
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 8), child: Text('${tpl['headTitle'] ?? 'بيانات الورقة'}', style: t.titleSmall)),
          for (final f in l(tpl['fields']).where((f) => f['group'] == 'head'))
            _input('${f['label']}', draft['${f['key']}'] ?? pv['${f['key']}'] ?? '', (v) => draft['${f['key']}'] = v,
                lines: f['type'] == 'textarea' ? 3 : 1, key: ValueKey('${tpl['id']}-${f['key']}')),
        ],
        if (l(tpl['parties']).isNotEmpty) ...[
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 8), child: Text('${tpl['partiesTitle'] ?? 'الخصوم'}', style: t.titleSmall)),
          for (final p in l(tpl['parties'])) ...[
            Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${p['label']}', style: t.labelLarge)),
            for (final k in [
              ['nameKey', 'nameLabel', 'الاسم', 'Name'],
              ['capKey', 'capLabel', 'الصفة / المهنة', 'Capacity / occupation'],
              ['addrKey', 'addrLabel', 'العنوان / الموطن', 'Address'],
              ['nidKey', 'nidLabel', 'الرقم القومي', 'National ID'],
            ])
              if (p[k[0]] != null)
                _input('${p[k[1]] ?? k[2]}', draft['${p[k[0]]}'] ?? pv['${p[k[0]]}'] ?? '', (v) => draft['${p[k[0]]}'] = v,
                    key: ValueKey('${tpl['id']}-${p[k[0]]}')),
          ],
        ],
        if (l(tpl['fields']).any((f) => f['group'] == 'body')) ...[
          Padding(padding: const EdgeInsets.only(top: 6, bottom: 8), child: Text(context.tr('نصوص الورقة. كل سطر فقرة.', 'Paper text. Each line is a paragraph.'), style: t.titleSmall)),
          for (final f in l(tpl['fields']).where((f) => f['group'] == 'body')) ...[
            _input('${f['label']}', draft['${f['key']}'] ?? pv['${f['key']}'] ?? '', (v) => draft['${f['key']}'] = v,
                lines: (f['rows'] as num?)?.toInt() ?? 6, key: ValueKey('${tpl['id']}-${f['key']}')),
            if (f['hint'] != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${f['hint']}', style: t.bodySmall)),
          ],
        ],
        if (tpl['formNote'] != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Text(
              '${tpl['formNote']}'.replaceAll(RegExp(r'<[^>]*>'), ''),
              style: t.bodyMedium?.copyWith(height: 1.9, letterSpacing: 0.2),
              textDirection: TextDirection.rtl,
            ),
          ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
              onPressed: () {
                if (!openSheet(renderPaperHtml(cur!, draft, office, standalone: true))) {
                  _say(context.tr('منع المتصفح فتح النافذة. اسمح بالنوافذ المنبثقة لهذا الموقع.', 'The browser blocked the new tab. Allow pop-ups for this site.'), err: true);
                }
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: Text(context.tr('معاينة A4 وطباعة / PDF', 'A4 preview and print / PDF'))),
          OutlinedButton.icon(onPressed: _saveDraft, icon: const Icon(Icons.save_outlined, size: 18), label: Text(context.tr('حفظ المسودة', 'Save draft'))),
          TextButton(
              onPressed: () {
                draft = {};
                _rerender();
              },
              child: Text(context.tr('إعادة للنص الأصلي', 'Reset to original text'))),
        ]),
        const SizedBox(height: 6),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: _importOld,
                icon: const Icon(Icons.history, size: 18),
                label: Text(context.tr('استيراد مسودات ومكتب الأداة القديمة من هذا المتصفح', 'Import office and drafts from the old tool in this browser')))),
        if (uid == null)
          Text(context.tr('بدون تسجيل دخول تستطيع المعاينة والطباعة، لكن لا يُحفظ شيء.', 'Without signing in you can preview and print, but nothing is saved.'), style: t.bodySmall),
        if (uid == null) TextButton(onPressed: () => context.go('/profile'), child: Text(context.tr('تسجيل الدخول', 'Sign in'))),
        if (msg != null) Text(msg!, style: t.bodyMedium?.copyWith(color: msgErr ? err : null, fontWeight: FontWeight.w600)),
        Text(context.tr('شعار المكتب لم يُبنَ بعد. الخط في المعاينة والطباعة هو خط جهازك العربي.', 'An office logo is not built yet. The preview and print use your device\'s Arabic font.'),
            style: t.bodySmall),
      ]),
    );
    return form;
  }
}
