import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Port of the lawyer-papers renderer. Templates are the 57 papers from the
/// existing tool, converted once to assets/papers/papers.json. The text is
/// unchanged. Rendering produces an A4 HTML page used for preview and print.
const categoryOrder = ['صحف دعاوى', 'طعون', 'إنذارات', 'عقود', 'توكيلات', 'محاضر وضبط', 'إحضار', 'مذكرات وطلبات', 'إعلانات'];
const _ordinals = [
  'أولاً', 'ثانياً', 'ثالثاً', 'رابعاً', 'خامساً', 'سادساً', 'سابعاً', 'ثامناً', 'تاسعاً', 'عاشراً',
  'حادي عشر', 'ثاني عشر', 'ثالث عشر', 'رابع عشر', 'خامس عشر', 'سادس عشر', 'سابع عشر', 'ثامن عشر', 'تاسع عشر', 'عشرون'
];
const officeKeys = ['officeName', 'lawyerName', 'grade', 'gradeText', 'syndNo', 'syndName', 'officeAddr', 'place', 'dateText'];
const gradeMap = {'محامي': 'المحامي', 'محامي استئناف': 'المحامي بالاستئناف', 'محامي نقض': 'المحامي بالنقض'};

List<Map<String, dynamic>>? _cache;
Future<List<Map<String, dynamic>>> loadPapers() async {
  if (_cache != null) return _cache!;
  final raw = await rootBundle.loadString('assets/papers/papers.json');
  _cache = [for (final e in jsonDecode(raw) as List) Map<String, dynamic>.from(e as Map)];
  return _cache!;
}

String _esc(Object? s) =>
    '${s ?? ''}'.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

List<Map<String, dynamic>> _l(Object? v) => v is List ? [for (final e in v) Map<String, dynamic>.from(e as Map)] : [];

String fieldDefault(Map t, String key) {
  for (final f in _l(t['fields'])) {
    if (f['key'] == key && f['default'] != null) return '${f['default']}';
  }
  for (final p in _l(t['parties'])) {
    if (p['nameKey'] == key) return '${p['nameDef'] ?? ''}';
    if (p['capKey'] == key) return '${p['capDef'] ?? ''}';
    if (p['addrKey'] == key) return '${p['addrDef'] ?? ''}';
    if (p['nidKey'] == key) return '${p['nidDef'] ?? ''}';
  }
  return '';
}

final _ph = RegExp(r'\{\{\s*([^{}]*?)\s*\}\}');

/// Replaces every {{key}} with its value. A value may itself contain
/// placeholders (a field default like "مطالبة بمبلغ {{amount}}"), so this
/// repeats until nothing changes. Anything still unresolved becomes a dotted
/// blank a lawyer can fill by hand, never a raw {{...}}.
String _resolve(String s, Map<String, String> v) {
  var out = s;
  for (var i = 0; i < 6; i++) {
    final next = out.replaceAllMapped(_ph, (m) {
      final x = v[m[1]];
      return (x == null || x.trim().isEmpty) ? '............' : x;
    });
    if (next == out) break;
    out = next;
  }
  // Safety net: any placeholder left over (unknown key, stray braces) is a
  // blank, never printed raw.
  return out.replaceAllMapped(_ph, (_) => '............');
}

String _deep(Object? s, Map<String, String> v) => _resolve('${s ?? ''}', v);

List<String> _lines(String s) => s.split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

const _css = '''
.bar{text-align:center;padding:8px;font-family:sans-serif}.bar button{font-size:15px;padding:8px 18px;cursor:pointer}
@page{size:A4;margin:11mm 14mm 10mm}
*{box-sizing:border-box}
@font-face{font-family:'Amiri';src:url('FONTBASEAmiri-Regular.ttf') format('truetype');font-weight:400;font-display:block}
@font-face{font-family:'Amiri';src:url('FONTBASEAmiri-Bold.ttf') format('truetype');font-weight:700;font-display:block}
@font-face{font-family:'PlexArabic';src:url('FONTBASEIBMPlexSansArabic-Regular.ttf') format('truetype');font-weight:400;font-display:block}
@font-face{font-family:'PlexArabic';src:url('FONTBASEIBMPlexSansArabic-SemiBold.ttf') format('truetype');font-weight:600;font-display:block}
body{margin:0;background:#e9e6df;font-family:"Amiri","PlexArabic","Traditional Arabic","Noto Naskh Arabic",serif;color:#1b1b1b}
.sheet{width:210mm;min-height:297mm;background:#fff;margin:8px auto;padding:11mm 14mm 10mm;font-size:11pt;line-height:1.75}
.sheet-head{display:flex;align-items:flex-start;gap:6mm;border-bottom:2px solid #1b1b1b;padding-bottom:3mm;margin-bottom:3mm}
.office{flex:1;text-align:center;font-size:10.5pt;line-height:1.6}
.office .oname{font-size:12.5pt;font-weight:700}
.doc-title{text-align:center;margin:3mm 0 2mm}
.doc-title .court{font-size:13pt;font-weight:700}
.doc-title .circuit{font-size:11.5pt;margin-top:1px}
.doc-title .kind{font-size:16pt;font-weight:700;margin-top:2.5mm}
.doc-title .kind-line{width:45mm;height:2px;background:#1b1b1b;margin:2mm auto 0}
.doc-title .subject{font-size:11pt;margin-top:2.5mm}
.parties{margin:0 0 3mm}.party{margin:0 0 2mm;text-align:justify}.party .plabel{font-weight:700}
h2.sec{font-size:12pt;font-weight:700;text-align:center;margin:2.5mm 0 1.5mm}
ol.paras{list-style:none;margin:0;padding:0;counter-reset:p}
ol.paras>li{counter-increment:p;position:relative;padding-inline-start:9mm;text-align:justify;margin:0 0 2mm}
ol.paras>li::before{content:counter(p) ".";position:absolute;inset-inline-start:0;top:0;font-weight:700}
ol.reqs{list-style:none;margin:0;padding:0}
ol.reqs>li{position:relative;padding-inline-start:14mm;text-align:justify;margin:0 0 2mm}
ol.reqs>li::before{content:attr(data-ord);position:absolute;inset-inline-start:0;top:0;font-weight:700}
.plain p{margin:0 0 2mm;text-align:justify}
.clause{margin:0 0 2.5mm;text-align:justify}.clause .ct{font-weight:700;display:block}
.closing{margin-top:1.5mm;font-size:11pt}
.sign{display:flex;justify-content:space-between;align-items:flex-end;margin-top:2mm;gap:8mm;break-inside:avoid}
.sign-date{font-size:11pt;white-space:nowrap}
.sign-lawyer{text-align:center;font-size:11pt;line-height:1.7;min-width:60mm}
.sign-lawyer .role{font-weight:700}.sign-lawyer .name{font-size:12.5pt;font-weight:700}.sign-lawyer .grade{font-size:10.5pt}
.stamp{margin:3mm auto 0;width:28mm;height:28mm;border:1px dashed #9aa8b6;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:8pt;color:#8b98a6}
.sign-grid{display:flex;justify-content:space-between;gap:8mm;margin-top:4mm;break-inside:avoid}
.sign-box{flex:1;text-align:center;font-size:11pt;line-height:1.9}.sign-box .st{font-weight:700;margin-bottom:2mm}
.notary-box{border:1px solid #9aa8b6;border-radius:4px;padding:2.5mm 4mm;margin-top:3mm;font-size:10.5pt;line-height:1.9;break-inside:avoid}
.notary-box .nt{font-weight:700;text-align:center;margin-bottom:2mm}
.doc-note{font-size:10.5pt;line-height:1.7;color:#5d6b7a;margin-top:2.5mm;text-align:center}
@media print{.bar{display:none}body{background:#fff}.sheet{width:auto;min-height:0;padding:0;margin:0}.stamp{display:none}h2.sec{break-after:avoid}ol.paras>li,ol.reqs>li,.clause,.sign,.sign-grid{break-inside:avoid}}
''';

/// Every field value for a template, with defaults filled in and every
/// {{placeholder}} already substituted, including a default that refers to
/// another field ("مطالبة بمبلغ {{amount}}"). Both the editor and the printed
/// sheet read from this, so neither can show a raw placeholder.
Map<String, String> paperValues(Map<String, dynamic> t, Map<String, String> draft, Map<String, String> office) {
  String val(String k) => draft[k] ?? fieldDefault(t, k);
  final v = <String, String>{};
  for (final f in _l(t['fields'])) {
    v['${f['key']}'] = val('${f['key']}');
  }
  for (final p in _l(t['parties'])) {
    for (final k in ['nameKey', 'capKey', 'addrKey', 'nidKey']) {
      if (p[k] != null) v['${p[k]}'] = val('${p[k]}');
    }
  }
  for (final k in officeKeys) {
    v[k] = office[k] ?? '';
  }
  for (var pass = 0; pass < 6; pass++) {
    var changed = false;
    for (final k in v.keys.toList()) {
      final before = v[k] ?? '';
      final after = _resolve(before, v);
      if (after != before) {
        v[k] = after;
        changed = true;
      }
    }
    if (!changed) break;
  }
  return v;
}

String renderPaperHtml(Map<String, dynamic> t, Map<String, String> draft, Map<String, String> office, {bool standalone = false}) {
  String val(String k) => draft[k] ?? fieldDefault(t, k);
  String ov(String k) => office[k] ?? '';
  final v = paperValues(t, draft, office);

  final on = ov('officeName'), ln = ov('lawyerName'), gt = ov('gradeText'), sn = ov('syndNo'), sname = ov('syndName'), oa = ov('officeAddr');
  final lines = StringBuffer();
  if (on.isNotEmpty) lines.write('<div class="oname">${_esc(on)}</div>');
  if (ln.isNotEmpty || gt.isNotEmpty) lines.write('<div class="oline">${_esc(ln)}${gt.isNotEmpty ? ' — ${_esc(gt)}' : ''}</div>');
  if (sn.isNotEmpty) {
    lines.write('<div class="oline">قيد نقابة المحامين رقم ${_esc(sn)}${sname.isNotEmpty ? ' — ${_esc(sname)}' : ''}</div>');
  } else if (sname.isNotEmpty) {
    lines.write('<div class="oline">${_esc(sname)}</div>');
  }
  if (oa.isNotEmpty) lines.write('<div class="oline">${_esc(oa)}</div>');
  final html = StringBuffer('<div class="sheet-head"><div class="office">$lines</div></div>');

  String parties() {
    final ps = _l(t['parties']);
    final out = StringBuffer();
    for (var i = 0; i < ps.length; i++) {
      final p = ps[i];
      var name = val('${p['nameKey']}');
      if (name.isEmpty) name = '....................................';
      var s = '<span class="plabel">${_esc(p['label'])}:</span> السيد/ ${_esc(name)}';
      if (p['capKey'] != null && val('${p['capKey']}').isNotEmpty) s += '، ${_esc(val('${p['capKey']}'))}';
      if (p['addrKey'] != null && val('${p['addrKey']}').isNotEmpty) {
        s += '، ${p['addrPrefix'] ?? 'المقيم في'} ${_esc(val('${p['addrKey']}'))}';
      }
      if (p['nidKey'] != null && val('${p['nidKey']}').isNotEmpty) s += '، ويحمل رقم قومي ${_esc(val('${p['nidKey']}'))}';
      if (i == 0 && p['domicile'] != false) {
        s += '، ومحله المختار ${_esc(on)} الكائن بـ${_esc(oa.isEmpty ? '............' : oa)}';
      }
      out.write('<div class="party">$s.</div>');
    }
    return out.toString();
  }

  String section(Map b, String list) {
    final items = _lines(val('${b['key']}')).map((x) => _deep(x, v)).toList();
    if (items.isEmpty) return '';
    String inner;
    if (list == 'numbers') {
      inner = '<ol class="paras">${items.map((x) => '<li>${_esc(x)}</li>').join()}</ol>';
    } else if (list == 'ordinals') {
      inner = '<ol class="reqs">${[
        for (var i = 0; i < items.length; i++) '<li data-ord="${i < _ordinals.length ? _ordinals[i] : '${i + 1}.'}">${_esc(items[i])}</li>'
      ].join()}</ol>';
    } else if (list == 'clauses') {
      inner = items.map((x) {
        final parts = x.split('||');
        if (parts.length > 1) return '<div class="clause"><span class="ct">${_esc(parts[0].trim())}</span>${_esc(parts.sublist(1).join('||').trim())}</div>';
        return '<div class="clause">${_esc(x)}</div>';
      }).join();
    } else {
      inner = '<div class="plain">${items.map((x) => '<p>${_esc(x)}</p>').join()}</div>';
    }
    return (b['title'] != null && '${b['title']}'.isNotEmpty ? '<h2 class="sec">${_esc(b['title'])}</h2>' : '') + inner;
  }

  String sign(Map b) {
    final mode = '${b['mode'] ?? 'lawyer'}';
    if (mode == 'lawyer') {
      return '<div class="sign"><div class="sign-date">${_esc(ov('place'))} في ${_esc(ov('dateText'))}</div><div class="sign-lawyer">'
          '<div class="role">${_esc(b['role'] ?? 'وكيل المدعي')}</div>'
          '<div class="name">المحامي / ${_esc(ln.isEmpty ? '................' : ln)}</div>'
          '${gt.isNotEmpty ? '<div class="grade">${_esc(gt)}</div>' : ''}'
          '${sn.isNotEmpty ? '<div class="grade">قيد رقم ${_esc(sn)}</div>' : ''}'
          '<div class="stamp">ختم المكتب</div></div></div>';
    }
    String box(String x, {bool date = false}) =>
        '<div class="sign-box"><div class="st">${_esc(x)}</div><div class="ln">الاسم: ..............................</div><div class="ln">التوقيع: ..............................</div>${date ? '<div class="ln">التاريخ: ..............................</div>' : ''}</div>';
    if (mode == 'parties') {
      final items = (b['items'] as List?)?.map((e) => '$e').toList() ?? ['الطرف الأول', 'الطرف الثاني'];
      return '<div class="sign-grid">${items.map(box).join()}</div>';
    }
    if (mode == 'notary') {
      final items = (b['items'] as List?)?.map((e) => '$e').toList() ?? ['الطرف الأول (الموكِّل)', 'الطرف الثاني (الوكيل)'];
      return '<div class="sign-grid">${items.map((x) => box(x, date: true)).join()}</div>'
          '<div class="notary-box"><div class="nt">تصديق مكتب التوثيق</div>'
          '<div>الموثق: .................................................  التوقيع والخاتم: ......................</div>'
          '<div>رقم القيد: ..............................  التاريخ: ..............................</div></div>';
    }
    return '<div class="sign-grid"><div class="sign-box" style="max-width:70mm;margin:0 auto"><div class="st">${_esc(b['role'] ?? 'التوقيع')}</div><div class="ln">..............................</div></div></div>';
  }

  for (final b in _l(t['blocks'])) {
    switch (b['type']) {
      case 'title':
        final court = _deep(b['court'], v), circuit = _deep(b['circuit'], v);
        final kind = _deep(b['text'] ?? t['label'], v), subject = _deep(b['subject'], v);
        html.write('<div class="doc-title">'
            '${court.isNotEmpty ? '<div class="court">${_esc(court)}</div>' : ''}'
            '${circuit.isNotEmpty ? '<div class="circuit">${_esc(circuit)}</div>' : ''}'
            '${kind.isNotEmpty ? '<div class="kind">${_esc(kind)}</div><div class="kind-line"></div>' : ''}'
            '${subject.isNotEmpty ? '<div class="subject">${_esc(subject)}</div>' : ''}</div>');
      case 'parties':
        html.write('<div class="parties">${parties()}</div>');
      case 'lead':
        html.write(section({'key': b['key']}, 'none'));
      case 'section':
        html.write(section(b, '${b['list'] ?? 'none'}'));
      case 'closing':
        html.write('<div class="closing">${_esc(_deep(b['text'], v))}</div>');
      case 'note':
        html.write('<div class="doc-note">${_esc(_deep(b['text'], v))}</div>');
      case 'sign':
        html.write(sign(b));
    }
  }
  final fontBase = Uri.base.resolve('assets/assets/fonts/').toString();
  final css = _css.replaceAll('FONTBASE', fontBase);
  return '<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><style>$css</style></head><body>${standalone ? '<div class="bar"><button onclick="print()">طباعة / حفظ PDF</button></div>' : ''}<div class="sheet">$html</div><script>function f(){var w=innerWidth;document.body.style.zoom=w<830?(w-16)/794:1}f();addEventListener("resize",f);addEventListener("beforeprint",function(){document.body.style.zoom=1});addEventListener("afterprint",f)</script></body></html>';
}
