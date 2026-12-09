import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'models.dart';
import 'local_store.dart';
import 'pick_file.dart';
import 'repo.dart';

/// Private clients, cases and fees. Everything here lives under /users/{uid}.
class ClientsTab extends StatefulWidget {
  const ClientsTab({super.key});
  @override
  State<ClientsTab> createState() => _ClientsTabState();
}

class _ClientsTabState extends State<ClientsTab> {
  WorkspaceRepo? _repo;
  String? _uid;
  Stream<List<Client>>? _stream;
  Client? _sel;
  bool _isNew = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final u = context.auth.user;
    if (u?.uid != _uid) {
      _uid = u?.uid;
      _sel = null;
      _repo = u == null ? null : WorkspaceRepo(u.uid);
      _stream = _repo?.watch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_repo == null) {
      return HoverCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('سجّل الدخول لتفتح عملاءك', 'Sign in to open your clients'), style: t.titleMedium),
          const SizedBox(height: 8),
          Text(
              context.tr('بيانات العملاء والأتعاب خاصة بك وحدك، ومحفوظة في حسابك. لا يراها أحد غيرك.',
                  'Client and fee data is yours alone and saved in your account. Nobody else can see it.'),
              style: t.bodyMedium),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => context.go('/profile'), child: Text(context.tr('تسجيل الدخول', 'Sign in'))),
        ]),
      );
    }
    return StreamBuilder<List<Client>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
              context.tr('تعذّر تحميل العملاء من حسابك. لم يُعرض أي شيء كأنه محفوظ.',
                  'Could not load your clients from your account. Nothing is shown as saved.'),
              style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error));
        }
        if (!snap.hasData) return const Skeleton(height: 120);
        final all = sortForChase(snap.data!);
        final narrow = MediaQuery.sizeOf(context).width < 1150;
        final list = _list(context, all);
        if (_sel != null && !_isNew && !all.any((c) => c.id == _sel!.id)) _sel = null;
        final detail = _sel == null
            ? HoverCard(
                padding: const EdgeInsets.all(22),
                child: Text(
                    all.isEmpty
                        ? context.tr('لا عملاء بعد. أضف عميلاً أو استورد ملف الأتعاب القديم.',
                            'No clients yet. Add a client or import your old fees file.')
                        : context.tr('اختر عميلاً من القائمة.', 'Choose a client from the list.'),
                    style: t.bodyMedium))
            : ClientEditor(
                key: ValueKey(_sel!.id),
                client: _sel!,
                isNew: _isNew,
                repo: _repo!,
                onClose: () => setState(() => _sel = null),
                onSaved: () => setState(() => _isNew = false));
        if (narrow) return _sel == null ? list : detail;
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 340, child: list),
          const SizedBox(width: 16),
          Expanded(child: detail),
        ]);
      },
    );
  }

  Widget _list(BuildContext context, List<Client> all) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final agreed = all.fold<double>(0, (s, x) => s + x.totals.agreed);
    final paid = all.fold<double>(0, (s, x) => s + x.totals.paid);
    final rem = all.fold<double>(0, (s, x) => s + x.totals.remaining);
    final overdue = all.where((x) => x.overdueSince != null).length;
    Widget stat(String l, String v) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l, style: t.bodySmall),
      Text(v, style: t.titleMedium),
    ]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HoverCard(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            stat(context.tr('المتفق', 'Agreed'), money(agreed)),
            stat(context.tr('المسدد', 'Paid'), money(paid)),
            stat(context.tr('الباقي', 'Remaining'), money(rem)),
          ]),
          const SizedBox(height: 6),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(context.tr('عملاء متأخرون: $overdue', 'Overdue clients: $overdue'), style: t.bodySmall)),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: FilledButton.icon(
                onPressed: () => setState(() {
                      _sel = Client();
                      _isNew = true;
                    }),
                icon: const Icon(Icons.person_add_alt, size: 18),
                label: Text(context.tr('عميل جديد', 'New client')))),
        const SizedBox(width: 8),
        OutlinedButton.icon(
            onPressed: () => _import(context, all),
            icon: const Icon(Icons.upload_file, size: 18),
            label: Text(context.tr('استيراد ملف', 'Import file'))),
      ]),
      Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
              onPressed: () => _import(context, all, old: true),
              icon: const Icon(Icons.history, size: 18),
              label: Text(context.tr('استيراد من الأداة القديمة في هذا المتصفح', 'Import from the old tool in this browser')))),
      const SizedBox(height: 10),
      for (final cl in all)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: HoverCard(
            padding: const EdgeInsets.all(12),
            onTap: () => setState(() {
              _sel = Client.fromMap(cl.toMap());
              _isNew = false;
            }),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cl.name.isEmpty ? context.tr('بدون اسم', 'Unnamed') : cl.name, style: t.titleSmall),
              const SizedBox(height: 4),
              Text(
                  context.tr('الباقي ${money(cl.totals.remaining)} من ${money(cl.totals.agreed)}',
                      'Remaining ${money(cl.totals.remaining)} of ${money(cl.totals.agreed)}'),
                  style: t.bodySmall),
              if (cl.overdueSince != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                      context.tr('متأخر منذ ${daysSince(cl.overdueSince!)} يوماً', 'Overdue ${daysSince(cl.overdueSince!)} days'),
                      style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
        ),
      if (all.isNotEmpty)
        Text(context.tr('الترتيب: المتأخر أولاً ثم من عليه باقي.', 'Order: overdue first, then those with a balance.'),
            style: t.bodySmall?.copyWith(color: c.muted)),
    ]);
  }

  Future<void> _import(BuildContext context, List<Client> existing, {bool old = false}) async {
    String? text;
    try {
      text = old ? readLocal('lawyer_fees_v1') : await pickTextFile();
      if (old && text == null) {
        if (!context.mounted) return;
        _snack(context, context.tr('لا توجد بيانات أتعاب من الأداة القديمة في هذا المتصفح.', 'No fees data from the old tool in this browser.'));
        return;
      }
    } catch (_) {
      if (!context.mounted) return;
      _snack(context, context.tr('تعذّرت قراءة الملف.', 'Could not read the file.'));
      return;
    }
    if (text == null || !context.mounted) return;
    List<Client> parsed;
    try {
      final d = jsonDecode(text);
      if (d is! Map || d['clients'] is! List) throw const FormatException();
      parsed = [for (final e in d['clients'] as List) if (e is Map) Client.fromMap(e)];
    } catch (_) {
      _snack(context, context.tr('الملف ليس ملف أتعاب صالحاً. لم يُكتب شيء.', 'This is not a valid fees file. Nothing was written.'));
      return;
    }
    final ids = existing.map((e) => e.id).toSet();
    final over = parsed.where((p) => ids.contains(p.id)).length;
    final pays = parsed.fold<int>(0, (s, p) => s + p.payments.length);
    final cases = parsed.fold<int>(0, (s, p) => s + p.cases.length);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('معاينة الاستيراد', 'Import preview')),
        content: Text(ctx.tr(
            'عملاء: ${parsed.length}\nقضايا: $cases\nدفعات: $pays\nسيُستبدل: $over عميلاً موجوداً بنفس المعرّف.\nلن يُكتب شيء قبل ضغطك على «استيراد».',
            'Clients: ${parsed.length}\nCases: $cases\nPayments: $pays\nWill replace: $over existing clients with the same id.\nNothing is written until you press Import.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
          FilledButton(
              onPressed: parsed.isEmpty ? null : () => Navigator.pop(ctx, true), child: Text(ctx.tr('استيراد', 'Import'))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final n = await _repo!.importAll(parsed);
      if (context.mounted) _snack(context, context.tr('تم استيراد $n عميلاً.', 'Imported $n clients.'));
    } catch (_) {
      if (context.mounted) {
        _snack(context, context.tr('رفض الخادم الاستيراد. قد يكون بعض العملاء قد حُفظوا وبعضهم لا.',
            'The server refused the import. Some clients may be saved and some not.'));
      }
    }
  }
}

void _snack(BuildContext context, String m) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

class ClientEditor extends StatefulWidget {
  const ClientEditor(
      {super.key, required this.client, required this.isNew, required this.repo, required this.onClose, required this.onSaved});
  final Client client;
  final bool isNew;
  final WorkspaceRepo repo;
  final VoidCallback onClose, onSaved;
  @override
  State<ClientEditor> createState() => _ClientEditorState();
}

class _ClientEditorState extends State<ClientEditor> {
  late Client c = widget.client;
  bool dirty = false, saving = false;
  String? error;

  void _d(VoidCallback f) => setState(() {
        f();
        dirty = true;
      });

  Widget _field(String label, String value, void Function(String) on,
      {TextInputType? kind, int lines = 1, Key? key}) {
    return TextFormField(
      key: key,
      initialValue: value,
      keyboardType: kind,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
      onChanged: (v) {
        on(v);
        if (!dirty) setState(() => dirty = true);
      },
    );
  }

  Future<void> _save() async {
    if (c.name.trim().isEmpty) {
      setState(() => error = context.tr('اكتب اسم العميل أولاً.', 'Enter the client name first.'));
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.repo.save(c);
      if (!mounted) return;
      setState(() {
        saving = false;
        dirty = false;
      });
      widget.onSaved();
      _snack(context, context.tr('تم الحفظ في حسابك.', 'Saved to your account.'));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = context.tr('لم يُحفظ. رفض الخادم الطلب أو انقطع الاتصال. تغييراتك ما زالت هنا.',
            'Not saved. The server refused or the connection dropped. Your changes are still here.');
      });
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('حذف العميل؟', 'Delete this client?')),
        content: Text(ctx.tr('يُحذف العميل مع قضاياه ودفعاته نهائياً.', 'The client, cases and payments are deleted for good.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('حذف', 'Delete'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (!widget.isNew) await widget.repo.delete(c.id);
      widget.onClose();
    } catch (_) {
      if (mounted) setState(() => error = context.tr('لم يُحذف. رفض الخادم الطلب.', 'Not deleted. The server refused.'));
    }
  }

  Widget _h(String s) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(s, style: Theme.of(context).textTheme.titleMedium));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final tot = c.totals;
    final err = Theme.of(context).colorScheme.error;
    return HoverCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close), tooltip: context.tr('إغلاق', 'Close')),
          Expanded(child: Text(c.name.isEmpty ? context.tr('عميل جديد', 'New client') : c.name, style: t.titleLarge)),
          if (dirty) StatusChip(label: context.tr('تغييرات غير محفوظة', 'Unsaved changes')),
        ]),
        const SizedBox(height: 10),
        _field(context.tr('اسم العميل', 'Client name'), c.name, (v) => c.name = v),
        const SizedBox(height: 10),
        _field(context.tr('الهاتف', 'Phone'), c.phone, (v) => c.phone = v, kind: TextInputType.phone),
        const SizedBox(height: 10),
        _field(context.tr('ملاحظات', 'Notes'), c.notes, (v) => c.notes = v, lines: 3),
        _h(context.tr('القضايا', 'Cases')),
        for (final cs in c.cases)
          Padding(
            key: ValueKey(cs.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(context.tr('رقم القضية', 'Case no.'), cs.number, (v) => cs.number = v)),
              const SizedBox(width: 8),
              Expanded(child: _field(context.tr('المحكمة', 'Court'), cs.court, (v) => cs.court = v)),
              const SizedBox(width: 8),
              Expanded(child: _field(context.tr('الموضوع', 'Subject'), cs.subject, (v) => cs.subject = v)),
              IconButton(
                  onPressed: () => _d(() => c.cases.remove(cs)),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: context.tr('حذف', 'Delete')),
            ]),
          ),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: () => _d(() => c.cases.add(CaseRec())),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.tr('إضافة قضية', 'Add case')))),
        _h(context.tr('الأتعاب', 'Fees')),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: _field(context.tr('الأتعاب المتفق عليها', 'Agreed fee'), c.feeAmount == 0 ? '' : money(c.feeAmount).replaceAll(',', ''),
                  (v) => setState(() => c.feeAmount = numOf(v)),
                  kind: TextInputType.number)),
          const SizedBox(width: 8),
          Expanded(
              child: _field(context.tr('تاريخ الاستحقاق (YYYY-MM-DD)', 'Due date (YYYY-MM-DD)'), c.feeDueDate, (v) => c.feeDueDate = v)),
        ]),
        const SizedBox(height: 10),
        _field(context.tr('شروط السداد', 'Payment terms'), c.feeTerms, (v) => c.feeTerms = v, lines: 2),
        const SizedBox(height: 10),
        Text(
            context.tr('المسدد ${money(tot.paid)} · الباقي ${money(tot.remaining)}${tot.over > 0 ? ' · زيادة ${money(tot.over)}' : ''}',
                'Paid ${money(tot.paid)} · Remaining ${money(tot.remaining)}${tot.over > 0 ? ' · Over ${money(tot.over)}' : ''}'),
            style: t.titleSmall),
        if (c.overdueSince != null)
          Text(context.tr('متأخر منذ ${daysSince(c.overdueSince!)} يوماً (من ${c.overdueSince})',
              'Overdue ${daysSince(c.overdueSince!)} days (since ${c.overdueSince})'),
              style: t.bodySmall?.copyWith(color: err, fontWeight: FontWeight.w600)),
        _h(context.tr('الأقساط', 'Instalments')),
        for (final i in c.schedule)
          Padding(
            key: ValueKey(i.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(context.tr('الاستحقاق', 'Due'), i.due, (v) => i.due = v)),
              const SizedBox(width: 8),
              Expanded(
                  child: _field(context.tr('المبلغ', 'Amount'), i.amount == 0 ? '' : money(i.amount).replaceAll(',', ''),
                      (v) => setState(() => i.amount = numOf(v)),
                      kind: TextInputType.number)),
              IconButton(
                  onPressed: () => _d(() => c.schedule.remove(i)),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: context.tr('حذف', 'Delete')),
            ]),
          ),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: () => _d(() => c.schedule.add(Instalment(due: todayStr()))),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.tr('إضافة قسط', 'Add instalment')))),
        _h(context.tr('المدفوعات', 'Payments')),
        for (var k = 0; k < c.payments.length; k++)
          Padding(
            key: ValueKey(c.payments[k].id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _field(context.tr('التاريخ', 'Date'), c.payments[k].date, (v) => c.payments[k].date = v)),
              const SizedBox(width: 8),
              Expanded(
                  child: _field(context.tr('المبلغ', 'Amount'),
                      c.payments[k].amount == 0 ? '' : money(c.payments[k].amount).replaceAll(',', ''),
                      (v) => setState(() => c.payments[k].amount = numOf(v)),
                      kind: TextInputType.number)),
              const SizedBox(width: 8),
              Expanded(child: _field(context.tr('الطريقة', 'Method'), c.payments[k].method, (v) => c.payments[k].method = v)),
              IconButton(
                  onPressed: () => _showDoc(context, 'receipt', k),
                  icon: const Icon(Icons.receipt_long_outlined),
                  tooltip: context.tr('إيصال', 'Receipt')),
              IconButton(
                  onPressed: () => _d(() => c.payments.removeAt(k)),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: context.tr('حذف', 'Delete')),
            ]),
          ),
        Wrap(spacing: 8, children: [
          TextButton.icon(
              onPressed: () => _d(() => c.payments.add(Payment())),
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.tr('تسجيل دفعة', 'Record payment'))),
          TextButton.icon(
              onPressed: () => _showDoc(context, 'statement', 0),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Text(context.tr('كشف حساب', 'Statement'))),
        ]),
        Text(
            context.tr('الإيصال والكشف يُعرضان على الشاشة من السجل المحفوظ هنا. الطباعة وحفظ PDF لم تُبنَ بعد في هذا الإصدار.',
                'Receipts and statements are shown on screen from the record here. Printing and PDF are not built in this version yet.'),
            style: t.bodySmall),
        _h(context.tr('المتابعات', 'Follow-ups')),
        for (final r in c.reminders)
          Padding(
            key: ValueKey(r.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 2, child: _field(context.tr('التاريخ', 'Date'), r.date, (v) => r.date = v)),
              const SizedBox(width: 8),
              Expanded(flex: 4, child: _field(context.tr('ملاحظة', 'Note'), r.note, (v) => r.note = v)),
              IconButton(
                  onPressed: () => _d(() => c.reminders.remove(r)),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: context.tr('حذف', 'Delete')),
            ]),
          ),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: () => _d(() => c.reminders.add(Reminder())),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.tr('تسجيل متابعة', 'Log follow-up')))),
        Text(context.tr('المتابعات سجل بما تم، وليست تنبيهات تصلك. التنبيهات التلقائية لم تُبنَ بعد.',
            'Follow-ups are a log of what you did, not alerts that reach you. Automatic alerts are not built yet.'),
            style: t.bodySmall),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: t.bodyMedium?.copyWith(color: err, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 16),
        Row(children: [
          FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined, size: 18),
              label: Text(context.tr('حفظ', 'Save'))),
          const SizedBox(width: 8),
          TextButton(onPressed: _delete, child: Text(context.tr('حذف العميل', 'Delete client'))),
        ]),
      ]),
    );
  }

  void _showDoc(BuildContext context, String kind, int idx) {
    final t = Theme.of(context).textTheme;
    final tot = c.totals;
    final pays = [...c.payments]..sort((a, b) => a.date.compareTo(b.date));
    Widget body;
    if (kind == 'receipt') {
      final p = c.payments[idx];
      final sorted = pays.indexOf(p);
      final upTo = pays.take(sorted + 1).fold<double>(0, (s, x) => s + x.amount);
      final after = (c.feeAmount - upTo) > 0 ? c.feeAmount - upTo : 0.0;
      final no = '${(sorted + 1).toString().padLeft(3, '0')}/${p.date.length >= 4 ? p.date.substring(0, 4) : ''}';
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('إيصال سداد أتعاب', 'Fee payment receipt'), style: t.headlineSmall),
        Text(context.tr('رقم الإيصال: $no · التاريخ: ${p.date}', 'Receipt no. $no · Date: ${p.date}')),
        const SizedBox(height: 12),
        Text(context.tr('استلمنا من ${c.name} مبلغ ${money(p.amount)} (${p.method}).', 'Received from ${c.name}: ${money(p.amount)} (${p.method}).')),
        const SizedBox(height: 12),
        Text(context.tr('الأتعاب المتفق عليها: ${money(c.feeAmount)}', 'Agreed fee: ${money(c.feeAmount)}')),
        Text(context.tr('المسدد حتى هذا الإيصال: ${money(upTo)}', 'Paid up to this receipt: ${money(upTo)}')),
        Text(context.tr('الباقي: ${money(after)}', 'Remaining: ${money(after)}')),
      ]);
    } else {
      var run = 0.0;
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('كشف حساب أتعاب', 'Fee statement'), style: t.headlineSmall),
        Text(c.name),
        const SizedBox(height: 12),
        Text(context.tr('الأتعاب المتفق عليها: ${money(tot.agreed)}', 'Agreed fee: ${money(tot.agreed)}')),
        const SizedBox(height: 8),
        if (pays.isEmpty) Text(context.tr('لا دفعات مسجلة.', 'No payments recorded.')),
        for (final p in pays)
          Builder(builder: (_) {
            run += p.amount;
            return Text('${p.date}  ·  ${money(p.amount)}  ·  ${p.method}  ·  ${context.tr('المتبقي', 'left')} ${money((c.feeAmount - run) > 0 ? c.feeAmount - run : 0)}');
          }),
        const SizedBox(height: 12),
        Text(context.tr('المسدد: ${money(tot.paid)}  ·  الباقي: ${money(tot.remaining)}', 'Paid: ${money(tot.paid)}  ·  Remaining: ${money(tot.remaining)}'),
            style: t.titleSmall),
      ]);
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: SizedBox(width: 520, child: SingleChildScrollView(child: body)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('إغلاق', 'Close')))],
      ),
    );
  }
}
