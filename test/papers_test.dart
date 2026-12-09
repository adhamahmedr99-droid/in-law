import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_law/features/workspace/papers_render.dart';

void main() {
  test('render all papers', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = File('assets/papers/papers.json').readAsStringSync();
    final list = [for (final e in jsonDecode(raw) as List) Map<String, dynamic>.from(e as Map)];
    final office = {'officeName': 'مكتب س', 'lawyerName': 'س ع', 'gradeText': 'المحامي', 'syndNo': '123', 'syndName': 'نقابة الإسكندرية', 'officeAddr': 'عنوان', 'place': 'الإسكندرية', 'dateText': '1 يناير 2026'};
    final out = <String, String>{};
    for (final t in list) { out['${t['id']}'] = renderPaperHtml(t, {}, office); }
    File('/tmp/dart-papers.json').writeAsStringSync(jsonEncode(out));
    expect(out.length, 57);
  });
}
