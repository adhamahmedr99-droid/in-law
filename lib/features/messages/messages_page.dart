import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';

/// Private messages between two lawyers.
///
/// Thread document id is the two uids sorted and joined with "__", so both
/// participants reach the same document and nobody else can name it.
/// Messages live at /dmThreads/{threadId}/messages/{id}. The rules allow only
/// the two participants to read or write.
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});
  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

String threadIdFor(String a, String b) {
  final l = [a, b]..sort();
  return '${l[0]}__${l[1]}';
}

String otherOf(String threadId, String me) {
  final parts = threadId.split('__');
  if (parts.length != 2) return '';
  return parts[0] == me ? parts[1] : parts[0];
}

class _MessagesPageState extends State<MessagesPage> {
  String? _openThread;
  String? _openName;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final me = context.auth.user;
    if (me == null) {
      return PageFrame(
        title: context.tr('الرسائل الخاصة', 'Private Messages'),
        subtitle: context.tr('محادثات مباشرة بين المحامين.', 'Direct conversations between lawyers.'),
        children: [Text(context.tr('سجّل الدخول لاستخدام الرسائل.', 'Sign in to use messages.'), style: t.bodyMedium)],
      );
    }
    if (_openThread != null) {
      return _ThreadView(
        threadId: _openThread!,
        title: _openName ?? '',
        onBack: () => setState(() {
          _openThread = null;
          _openName = null;
        }),
      );
    }
    return PageFrame(
      title: context.tr('الرسائل الخاصة', 'Private Messages'),
      subtitle: context.tr('لا يقرأ محادثتك إلا الطرفان.', 'Only the two of you can read a conversation.'),
      children: [
        _NewThreadButton(
          me: me.uid,
          onOpen: (id, name) => setState(() {
            _openThread = id;
            _openName = name;
          }),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('dmThreads')
              .where('uids', arrayContains: me.uid)
              .snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Text(
                  context.tr('تعذّرت قراءة المحادثات. تحقّق من الاتصال أو من نشر القواعد.',
                      'Could not read the conversations. Check the connection or that the rules are deployed.'),
                  style: t.bodyMedium);
            }
            final docs = [...(snap.data?.docs ?? const [])];
            docs.sort((a, b) {
              final x = a.data()['lastAt'], y = b.data()['lastAt'];
              final xt = x is Timestamp ? x.millisecondsSinceEpoch : 0;
              final yt = y is Timestamp ? y.millisecondsSinceEpoch : 0;
              return yt.compareTo(xt);
            });
            if (docs.isEmpty) {
              return Text(context.tr('لا محادثات بعد. ابدأ واحدة من «محادثة جديدة».', 'No conversations yet. Start one.'),
                  style: t.bodyMedium);
            }
            return Column(children: [
              for (final d in docs)
                _ThreadRow(
                  threadId: d.id,
                  me: me.uid,
                  data: d.data(),
                  onOpen: (id, name) => setState(() {
                    _openThread = id;
                    _openName = name;
                  }),
                ),
            ]);
          },
        ),
      ],
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({required this.threadId, required this.me, required this.data, required this.onOpen});
  final String threadId, me;
  final Map<String, dynamic> data;
  final void Function(String id, String name) onOpen;

  Future<String> _nameFor() async {
    final other = otherOf(threadId, me);
    try {
      final d = await FirebaseFirestore.instance.collection('publicProfiles').doc(other).get();
      final n = (d.data()?['displayName'] ?? '').toString();
      if (n.isNotEmpty) return n;
    } catch (_) {}
    return other;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return FutureBuilder<String>(
      future: _nameFor(),
      builder: (context, nameSnap) {
        final name = nameSnap.data ?? '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: HoverCard(
            padding: const EdgeInsets.all(12),
            onTap: name.isEmpty ? null : () => onOpen(threadId, name),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name.isEmpty ? context.tr('جارٍ التحميل…', 'Loading…') : name, style: t.titleSmall),
                  Text('${data['lastText'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                ]),
              ),
              Icon(Icons.chevron_left, color: c.muted, size: 18),
            ]),
          ),
        );
      },
    );
  }
}

class _NewThreadButton extends StatefulWidget {
  const _NewThreadButton({required this.me, required this.onOpen});
  final String me;
  final void Function(String id, String name) onOpen;
  @override
  State<_NewThreadButton> createState() => _NewThreadButtonState();
}

class _NewThreadButtonState extends State<_NewThreadButton> {
  String _q = '';
  String? _err;

  Future<void> _pick() async {
    _q = '';
    final chosen = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        final t = Theme.of(ctx).textTheme;
        return AlertDialog(
          title: Text(ctx.tr('محادثة جديدة', 'New conversation')),
          content: SizedBox(
            width: 460,
            height: 380,
            child: Column(children: [
              TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: ctx.tr('ابحث باسم المحامي', 'Search by the lawyer name')),
                onChanged: (v) => setLocal(() => _q = v.trim()),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _q.length < 2
                    ? Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Text(ctx.tr('اكتب حرفين على الأقل.', 'Type at least two letters.'), style: t.bodySmall))
                    : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('publicProfiles')
                            .orderBy('displayName')
                            .startAt([_q])
                            .endAt(['$_q\uf8ff'])
                            .limit(20)
                            .snapshots(),
                        builder: (ctx, snap) {
                          final docs = snap.data?.docs ?? const [];
                          if (snap.hasError) {
                            return Text(ctx.tr('تعذّر البحث.', 'Search failed.'), style: t.bodySmall);
                          }
                          if (docs.isEmpty) {
                            return Text(ctx.tr('لا نتائج.', 'No results.'), style: t.bodySmall);
                          }
                          return ListView(
                            children: [
                              for (final d in docs)
                                if (d.id != widget.me)
                                  ListTile(
                                    dense: true,
                                    title: Text('${d.data()['displayName'] ?? ''}'),
                                    subtitle: Text(
                                        '${d.data()['specialization'] ?? ''} ${d.data()['governorate'] ?? ''}'.trim(),
                                        style: t.bodySmall),
                                    onTap: () => Navigator.pop(ctx, {'uid': d.id, 'name': '${d.data()['displayName'] ?? ''}'}),
                                  ),
                            ],
                          );
                        },
                      ),
              ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('إغلاق', 'Close')))],
        );
      }),
    );
    if (chosen == null || !mounted) return;
    final other = chosen['uid'] as String;
    try {
      final id = threadIdFor(widget.me, other);
      final ref = FirebaseFirestore.instance.collection('dmThreads').doc(id);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'uids': [widget.me, other],
          'lastText': '',
          'lastAt': FieldValue.serverTimestamp(),
          'lastUid': widget.me,
        });
      }
      widget.onOpen(id, chosen['name'] as String);
    } catch (_) {
      if (mounted) setState(() => _err = context.tr('لم تُفتح المحادثة. رفض الخادم الطلب.', 'Could not open the conversation. The server refused.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FilledButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(context.tr('محادثة جديدة', 'New conversation'))),
      if (_err != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
      const SizedBox(height: 12),
    ]);
  }
}

class _ThreadView extends StatefulWidget {
  const _ThreadView({required this.threadId, required this.title, required this.onBack});
  final String threadId, title;
  final VoidCallback onBack;
  @override
  State<_ThreadView> createState() => _ThreadViewState();
}

class _ThreadViewState extends State<_ThreadView> {
  final _ctl = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _markRead() async {
    final u = context.auth.user;
    if (u == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(u.uid)
          .collection('reads')
          .doc(widget.threadId)
          .set({'at': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  Future<void> _send() async {
    final u = context.auth.user;
    final text = _ctl.text.trim();
    if (u == null || text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final thread = FirebaseFirestore.instance.collection('dmThreads').doc(widget.threadId);
      await thread.collection('messages').add({
        'authorUid': u.uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await thread.set({'lastText': text, 'lastAt': FieldValue.serverTimestamp(), 'lastUid': u.uid}, SetOptions(merge: true));
      _ctl.clear();
      await _markRead();
    } catch (_) {
      if (mounted) {
        setState(() => _err = context.tr('لم تُرسل الرسالة. رفض الخادم الطلب أو انقطع الاتصال.',
            'The message was not sent. The server refused or the connection dropped.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return PageFrame(
      title: widget.title,
      subtitle: context.tr('محادثة خاصة بينكما فقط.', 'A private conversation between the two of you.'),
      children: [
        TextButton.icon(
            onPressed: widget.onBack, icon: const Icon(Icons.arrow_forward, size: 18), label: Text(context.tr('كل المحادثات', 'All conversations'))),
        Container(
          constraints: const BoxConstraints(maxHeight: 420),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('dmThreads')
                .doc(widget.threadId)
                .collection('messages')
                .orderBy('createdAt')
                .limitToLast(200)
                .snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(context.tr('تعذّرت قراءة الرسائل.', 'Could not read the messages.'), style: t.bodyMedium);
              }
              final docs = snap.data?.docs ?? const [];
              if (docs.isEmpty) {
                return Text(context.tr('لا رسائل بعد.', 'No messages yet.'), style: t.bodyMedium);
              }
              return ListView(
                shrinkWrap: true,
                children: [
                  for (final d in docs)
                    Align(
                      alignment: d.data()['authorUid'] == context.auth.user?.uid
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        constraints: const BoxConstraints(maxWidth: 420),
                        decoration: BoxDecoration(
                          color: d.data()['authorUid'] == context.auth.user?.uid ? c.gold : c.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: c.border),
                        ),
                        child: Text('${d.data()['text'] ?? ''}', style: t.bodyMedium),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextField(
              controller: _ctl,
              minLines: 1,
              maxLines: 5,
              maxLength: 4000,
              decoration: InputDecoration(hintText: context.tr('اكتب رسالة…', 'Write a message…'), counterText: ''),
              onSubmitted: (_) => _send(),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: FilledButton(
                onPressed: _busy ? null : _send,
                child: Text(_busy ? context.tr('جارٍ الإرسال…', 'Sending…') : context.tr('إرسال', 'Send'))),
          ),
        ]),
        if (_err != null)
          Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
