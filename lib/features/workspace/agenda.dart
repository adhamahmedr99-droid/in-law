import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'models.dart';

/// A task or a court session / appointment. Stored at /users/{uid}/agenda/{id}.
class AgendaItem {
  AgendaItem({String? id, this.kind = 'task', this.title = '', String? date, this.time = '', this.place = '', this.note = '', this.done = false})
      : id = id ?? newId('ag'),
        date = date ?? todayStr();
  String id, kind, title, date, time, place, note;
  bool done;
  factory AgendaItem.fromMap(Map m) => AgendaItem(
      id: '${m['id'] ?? ''}'.isEmpty ? null : '${m['id']}',
      kind: m['kind'] == 'session' ? 'session' : 'task',
      title: '${m['title'] ?? ''}',
      date: '${m['date'] ?? ''}'.isEmpty ? null : '${m['date']}',
      time: '${m['time'] ?? ''}',
      place: '${m['place'] ?? ''}',
      note: '${m['note'] ?? ''}',
      done: m['done'] == true);
  Map<String, Object?> toMap() =>
      {'id': id, 'kind': kind, 'title': title, 'date': date, 'time': time, 'place': place, 'note': note, 'done': done};
}

class AgendaRepo {
  AgendaRepo(this.uid);
  final String uid;
  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('agenda');
  Stream<List<AgendaItem>> watch() => _col.snapshots().map((s) => [for (final d in s.docs) AgendaItem.fromMap({...d.data(), 'id': d.id})]);
  Future<void> save(AgendaItem i) => _col.doc(i.id).set(i.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();
}

class AgendaTab extends StatefulWidget {
  const AgendaTab({super.key});
  @override
  State<AgendaTab> createState() => _AgendaTabState();
}

class _AgendaTabState extends State<AgendaTab> {
  AgendaRepo? repo;
  String? uid;
  Stream<List<AgendaItem>>? stream;
  String? error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final u = context.auth.user;
    if (u?.uid != uid) {
      uid = u?.uid;
      repo = u == null ? null : AgendaRepo(u.uid);
      stream = repo?.watch();
    }
  }

  Future<void> _run(Future<void> Function() f) async {
    try {
      await f();
      if (mounted) setState(() => error = null);
    } catch (_) {
      if (mounted) {
        setState(() => error = context.tr('لم يُحفظ. رفض الخادم الطلب أو انقطع الاتصال.', 'Not saved. The server refused or the connection dropped.'));
      }
    }
  }

  Future<void> _edit(AgendaItem? existing, String kind) async {
    final it = existing == null ? AgendaItem(kind: kind) : AgendaItem.fromMap(existing.toMap());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        Widget f(String l, String v, void Function(String) on, {int lines = 1}) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
                initialValue: v,
                minLines: lines,
                maxLines: lines,
                decoration: InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true),
                onChanged: on));
        return AlertDialog(
          title: Text(it.kind == 'session' ? ctx.tr('جلسة أو موعد', 'Session or appointment') : ctx.tr('مهمة', 'Task')),
          content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                f(ctx.tr('العنوان', 'Title'), it.title, (v) => it.title = v),
                f(ctx.tr('التاريخ (YYYY-MM-DD)', 'Date (YYYY-MM-DD)'), it.date, (v) => it.date = v),
                f(ctx.tr('الوقت (اختياري)', 'Time (optional)'), it.time, (v) => it.time = v),
                if (it.kind == 'session') f(ctx.tr('المكان', 'Place'), it.place, (v) => it.place = v),
                f(ctx.tr('ملاحظات', 'Notes'), it.note, (v) => it.note = v, lines: 2),
              ]))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('حفظ', 'Save'))),
          ],
        );
      },
    );
    if (ok != true) return;
    if (it.title.trim().isEmpty || DateTime.tryParse(it.date) == null) {
      setState(() => error = context.tr('اكتب عنواناً وتاريخاً صحيحاً بصيغة YYYY-MM-DD.', 'Enter a title and a valid date as YYYY-MM-DD.'));
      return;
    }
    await _run(() => repo!.save(it));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (repo == null) {
      return HoverCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('سجّل الدخول لتفتح مهامك ومواعيدك', 'Sign in to open your tasks and calendar'), style: t.titleMedium),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => context.go('/profile'), child: Text(context.tr('تسجيل الدخول', 'Sign in'))),
        ]),
      );
    }
    return StreamBuilder<List<AgendaItem>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(context.tr('تعذّر تحميل مهامك. لم يُعرض أي شيء كأنه محفوظ.', 'Could not load your tasks. Nothing is shown as saved.'),
              style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error));
        }
        if (!snap.hasData) return const Skeleton(height: 120);
        final today = todayStr();
        final items = [...snap.data!]..sort((a, b) => ('${a.date} ${a.time}').compareTo('${b.date} ${b.time}'));
        final open = items.where((i) => !i.done).toList();
        final overdue = open.where((i) => i.date.compareTo(today) < 0).toList();
        final dueToday = open.where((i) => i.date == today).toList();
        final upcoming = open.where((i) => i.date.compareTo(today) > 0).toList();
        final done = items.where((i) => i.done).toList();
        Widget row(AgendaItem i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HoverCard(
                padding: const EdgeInsets.all(10),
                onTap: () => _edit(i, i.kind),
                child: Row(children: [
                  Checkbox(
                      value: i.done,
                      onChanged: (v) {
                        final c = AgendaItem.fromMap(i.toMap())..done = v == true;
                        _run(() => repo!.save(c));
                      }),
                  Icon(i.kind == 'session' ? Icons.gavel_outlined : Icons.check_circle_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.title, style: t.titleSmall?.copyWith(decoration: i.done ? TextDecoration.lineThrough : null)),
                    Text('${i.date}${i.time.isEmpty ? '' : ' · ${i.time}'}${i.place.isEmpty ? '' : ' · ${i.place}'}', style: t.bodySmall),
                  ])),
                  IconButton(
                      onPressed: () => _run(() => repo!.delete(i.id)),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: context.tr('حذف', 'Delete')),
                ]),
              ),
            );
        Widget group(String title, List<AgendaItem> l, {Color? color}) => l.isEmpty
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Text('$title (${l.length})', style: t.titleMedium?.copyWith(color: color))),
                for (final i in l) row(i),
              ]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                onPressed: () => _edit(null, 'task'), icon: const Icon(Icons.add_task, size: 18), label: Text(context.tr('مهمة جديدة', 'New task'))),
            OutlinedButton.icon(
                onPressed: () => _edit(null, 'session'),
                icon: const Icon(Icons.event, size: 18),
                label: Text(context.tr('جلسة أو موعد', 'New session'))),
          ]),
          const SizedBox(height: 6),
          Text(
              context.tr('التذكير هنا داخل التطبيق فقط: المتأخر والمستحق اليوم يظهران أول القائمة عند فتحها. لا تصلك إشعارات خارج التطبيق، فهذا يحتاج خادماً لم يُفعَّل بعد.',
                  'Reminders work inside the app only: overdue and due-today items appear first when you open it. No notifications reach you outside the app. That needs a server feature that is not enabled yet.'),
              style: t.bodySmall),
          if (error != null) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600))),
          if (items.isEmpty)
            Padding(padding: const EdgeInsets.only(top: 16), child: Text(context.tr('لا مهام ولا مواعيد بعد.', 'No tasks or sessions yet.'), style: t.bodyMedium)),
          group(context.tr('متأخرة', 'Overdue'), overdue, color: Theme.of(context).colorScheme.error),
          group(context.tr('اليوم', 'Today'), dueToday, color: context.c.goldText),
          group(context.tr('القادمة', 'Upcoming'), upcoming),
          group(context.tr('المنجزة', 'Done'), done),
        ]);
      },
    );
  }
}
