/// Private workspace records. Stored only at /users/{uid}/clients/{id}.
/// Mirrors the shape written by the lawyer-papers fees tool (fees-store.js),
/// so its JSON export imports without conversion.
double numOf(Object? v) {
  if (v is num) return v.isFinite ? v.toDouble() : 0;
  final s = (v ?? '').toString().replaceAll(RegExp(r'[^\d.\-]'), '');
  return double.tryParse(s) ?? 0;
}

String _s(Object? v) => v == null ? '' : v.toString();
String todayStr() => DateTime.now().toIso8601String().substring(0, 10);
String newId(String p) => '$p-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${(DateTime.now().microsecondsSinceEpoch % 99991).toRadixString(36)}';

class CaseRec {
  CaseRec({String? id, this.number = '', this.court = '', this.subject = ''}) : id = id ?? newId('cs');
  String id, number, court, subject;
  factory CaseRec.fromMap(Map m) =>
      CaseRec(id: _s(m['id']).isEmpty ? null : _s(m['id']), number: _s(m['number']), court: _s(m['court']), subject: _s(m['subject']));
  Map<String, Object?> toMap() => {'id': id, 'number': number, 'court': court, 'subject': subject};
}

class Instalment {
  Instalment({String? id, this.due = '', this.amount = 0, this.note = ''}) : id = id ?? newId('ins');
  String id, due, note;
  double amount;
  factory Instalment.fromMap(Map m) => Instalment(
      id: _s(m['id']).isEmpty ? null : _s(m['id']), due: _s(m['due']), amount: numOf(m['amount']), note: _s(m['note']));
  Map<String, Object?> toMap() => {'id': id, 'due': due, 'amount': amount, 'note': note};
}

class Payment {
  Payment({String? id, String? date, this.amount = 0, this.method = 'نقدي', this.note = ''})
      : id = id ?? newId('pay'),
        date = date ?? todayStr();
  String id, date, method, note;
  double amount;
  factory Payment.fromMap(Map m) => Payment(
      id: _s(m['id']).isEmpty ? null : _s(m['id']),
      date: _s(m['date']).isEmpty ? null : _s(m['date']),
      amount: numOf(m['amount']),
      method: _s(m['method']).isEmpty ? 'نقدي' : _s(m['method']),
      note: _s(m['note']));
  Map<String, Object?> toMap() => {'id': id, 'date': date, 'amount': amount, 'method': method, 'note': note};
}

class Reminder {
  Reminder({String? id, String? date, this.note = ''})
      : id = id ?? newId('rem'),
        date = date ?? todayStr();
  String id, date, note;
  factory Reminder.fromMap(Map m) => Reminder(
      id: _s(m['id']).isEmpty ? null : _s(m['id']), date: _s(m['date']).isEmpty ? null : _s(m['date']), note: _s(m['note']));
  Map<String, Object?> toMap() => {'id': id, 'date': date, 'note': note};
}

class Totals {
  const Totals(this.agreed, this.paid, this.remaining, this.over);
  final double agreed, paid, remaining, over;
}

class Client {
  Client({
    String? id,
    this.name = '',
    this.phone = '',
    String? createdAt,
    this.notes = '',
    List<CaseRec>? cases,
    this.feeAmount = 0,
    this.feeDueDate = '',
    this.feeTerms = '',
    List<Instalment>? schedule,
    List<Payment>? payments,
    List<Reminder>? reminders,
  })  : id = id ?? newId('cl'),
        createdAt = createdAt ?? todayStr(),
        cases = cases ?? [],
        schedule = schedule ?? [],
        payments = payments ?? [],
        reminders = reminders ?? [];

  String id, name, phone, createdAt, notes, feeDueDate, feeTerms;
  double feeAmount;
  List<CaseRec> cases;
  List<Instalment> schedule;
  List<Payment> payments;
  List<Reminder> reminders;

  /// Accepts both the app's own shape and the old tool's export shape.
  factory Client.fromMap(Map m) {
    List<T> list<T>(Object? v, T Function(Map) f) =>
        v is List ? [for (final e in v) if (e is Map) f(e)] : <T>[];
    final fee = m['fee'] is Map ? m['fee'] as Map : const {};
    return Client(
      id: _s(m['id']).isEmpty ? null : _s(m['id']),
      name: _s(m['name']),
      phone: _s(m['phone']),
      createdAt: _s(m['createdAt']).isEmpty ? null : _s(m['createdAt']),
      notes: _s(m['notes']),
      cases: list(m['cases'], CaseRec.fromMap),
      feeAmount: numOf(fee['amount']),
      feeDueDate: _s(fee['dueDate']),
      feeTerms: _s(fee['terms']),
      schedule: list(fee['schedule'], Instalment.fromMap),
      payments: list(m['payments'], Payment.fromMap),
      reminders: list(m['reminders'], Reminder.fromMap),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'createdAt': createdAt,
        'notes': notes,
        'cases': [for (final c in cases) c.toMap()],
        'fee': {
          'amount': feeAmount,
          'dueDate': feeDueDate,
          'terms': feeTerms,
          'schedule': [for (final i in schedule) i.toMap()],
        },
        'payments': [for (final p in payments) p.toMap()],
        'reminders': [for (final r in reminders) r.toMap()],
      };

  Totals get totals {
    final paid = payments.fold<double>(0, (s, p) => s + p.amount);
    final rem = feeAmount - paid;
    return Totals(feeAmount, paid, rem > 0 ? rem : 0, paid - feeAmount > 0 ? paid - feeAmount : 0);
  }

  /// Same rule as the old tool: first instalment not covered by payments and
  /// past due, else the fee due date when something is still owed.
  String? get overdueSince {
    final t = totals;
    if (t.remaining <= 0) return null;
    final today = todayStr();
    var left = t.paid;
    final insts = schedule.where((i) => i.amount > 0 && i.due.isNotEmpty).toList()
      ..sort((a, b) => a.due.compareTo(b.due));
    for (final i in insts) {
      if (left >= i.amount) {
        left -= i.amount;
        continue;
      }
      return i.due.compareTo(today) < 0 ? i.due : null;
    }
    if (feeDueDate.isNotEmpty && feeDueDate.compareTo(today) < 0) return feeDueDate;
    return null;
  }
}

int daysSince(String d) {
  final a = DateTime.tryParse(d);
  if (a == null) return 0;
  final n = DateTime.parse(todayStr()).difference(a).inDays;
  return n < 0 ? 0 : n;
}

List<Client> sortForChase(Iterable<Client> list) {
  final l = list.toList();
  l.sort((a, b) {
    final oa = a.overdueSince, ob = b.overdueSince;
    if (oa != null && ob == null) return -1;
    if (oa == null && ob != null) return 1;
    if (oa != null && ob != null && oa != ob) return oa.compareTo(ob);
    final ra = a.totals.remaining, rb = b.totals.remaining;
    if ((ra > 0) != (rb > 0)) return ra > 0 ? -1 : 1;
    return a.name.compareTo(b.name);
  });
  return l;
}

String money(double v) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(v.abs() == v.abs().roundToDouble() ? 0 : 2);
  final parts = s.split('.');
  final g = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${neg ? '-' : ''}$g${parts.length > 1 ? '.${parts[1]}' : ''}';
}
