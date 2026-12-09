import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';

/// Legal community: a discussion feed and one shared room.
///
/// Stored at /communityPosts/{id} (+ /replies) and /communityChat/{id}.
/// Anyone signed in can read; only the author can write their own words.
/// There is no automatic moderation: nothing here is scanned by a server.
class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});
  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return PageFrame(
      title: context.tr('المجتمع القانوني', 'Legal Community'),
      subtitle: context.tr('نقاشات مهنية ومحادثة جماعية بين المحامين المسجلين.',
          'Professional discussions and a shared room for registered lawyers.'),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, size: 18, color: c.goldText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  context.tr(
                      'ما تكتبه هنا يظهر لكل محامٍ مسجل. لا يوجد فحص آلي للمحتوى بعد (يحتاج Cloud Functions على خطة Blaze). زر «إبلاغ» يسجّل بلاغاً، لكن لا أحد يراجعه آلياً بعد.',
                      'What you write here is visible to every signed-in lawyer. There is no automatic content check yet (it needs Cloud Functions on the Blaze plan). The report button records a report, but nobody reviews it automatically yet.'),
                  style: t.bodySmall),
            ),
          ]),
        ),
        Row(children: [
          _TabButton(label: context.tr('المناقشات', 'Discussions'), on: _tab == 0, onTap: () => setState(() => _tab = 0)),
          const SizedBox(width: 8),
          _TabButton(label: context.tr('المحادثة الجماعية', 'Shared room'), on: _tab == 1, onTap: () => setState(() => _tab = 1)),
        ]),
        if (_tab == 0) const _Feed() else const _Room(),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return HoverCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      onTap: onTap,
      child: Text(label,
          style: TextStyle(color: on ? c.text : c.muted, fontWeight: on ? FontWeight.w700 : FontWeight.w500)),
    );
  }
}

String _when(BuildContext context, Object? ts) {
  if (ts is! Timestamp) return context.tr('الآن', 'now');
  final d = ts.toDate();
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return context.tr('الآن', 'now');
  if (diff.inMinutes < 60) return context.tr('قبل ${diff.inMinutes} دقيقة', '${diff.inMinutes} min ago');
  if (diff.inHours < 24) return context.tr('قبل ${diff.inHours} ساعة', '${diff.inHours} h ago');
  final two = d.day.toString().padLeft(2, '0');
  final m = d.month.toString().padLeft(2, '0');
  return '$two/$m/${d.year}';
}

String _failText(BuildContext context) => context.tr(
    'لم يُنفَّذ. رفض الخادم الطلب أو انقطع الاتصال.', 'It did not go through. The server refused or the connection dropped.');

/// Text box + send button shared by the feed, replies and the room.
class _Composer extends StatefulWidget {
  const _Composer({required this.hint, required this.action, required this.onSend});
  final String hint, action;
  final Future<void> Function(String text) onSend;
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _ctl = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctl.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await widget.onSend(text);
      _ctl.clear();
    } catch (_) {
      if (mounted) setState(() => _err = _failText(context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextField(
            controller: _ctl,
            minLines: 1,
            maxLines: 6,
            maxLength: 4000,
            decoration: InputDecoration(hintText: widget.hint, counterText: ''),
            onSubmitted: (_) => _send(),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? context.tr('جارٍ الإرسال…', 'Sending…') : widget.action),
          ),
        ),
      ]),
      if (_err != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600)),
        ),
      const SizedBox(height: 4),
    ]);
  }
}

class _Feed extends StatefulWidget {
  const _Feed();
  @override
  State<_Feed> createState() => _FeedState();
}

class _FeedState extends State<_Feed> {
  String? _err;
  final _seenAt = DateTime.now();

  CollectionReference<Map<String, dynamic>> get _posts =>
      FirebaseFirestore.instance.collection('communityPosts');

  Future<void> _post(String text) async {
    final u = context.auth.user;
    if (u == null) throw StateError('no user');
    final name = (context.auth.account?.displayName ?? context.auth.published?.displayName) ?? u.email ?? '';
    await _posts.add({
      'authorUid': u.uid,
      'authorName': name,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (context.auth.user == null) {
      return Text(context.tr('سجّل الدخول للمشاركة في المجتمع.', 'Sign in to take part in the community.'),
          style: t.bodyMedium);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Composer(
          hint: context.tr('اكتب سؤالاً أو ملاحظة مهنية…', 'Ask a question or share a professional note…'),
          action: context.tr('نشر', 'Post'),
          onSend: _post),
      if (_err != null) Text(_err!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _posts.orderBy('createdAt', descending: true).limit(50).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Text(
                context.tr('تعذّرت قراءة المناقشات. تحقّق من الاتصال، أو أن القواعد لم تُنشر بعد.',
                    'Could not read the discussions. Check the connection, or that the rules are deployed.'),
                style: t.bodyMedium);
          }
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return Text(context.tr('لا مناقشات بعد. ابدأ الأولى.', 'No discussions yet. Start the first one.'),
                style: t.bodyMedium);
          }
          final fresh = docs.where((d) {
            final ts = d.data()['createdAt'];
            return ts is Timestamp && ts.toDate().isAfter(_seenAt);
          }).length;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (fresh > 0)
              Text(context.tr('جديد منذ فتحك الصفحة: $fresh', 'New since you opened this page: $fresh'),
                  style: t.bodySmall?.copyWith(color: context.c.goldText, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            for (final d in docs) _PostCard(postId: d.id, data: d.data()),
          ]);
        },
      ),
    ]);
  }
}

class _PostCard extends StatefulWidget {
  const _PostCard({required this.postId, required this.data});
  final String postId;
  final Map<String, dynamic> data;
  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool _open = false;
  String? _msg;

  Future<void> _reply(String text) async {
    final u = context.auth.user;
    if (u == null) throw StateError('no user');
    final name = (context.auth.account?.displayName ?? context.auth.published?.displayName) ?? u.email ?? '';
    await FirebaseFirestore.instance
        .collection('communityPosts')
        .doc(widget.postId)
        .collection('replies')
        .add({'authorUid': u.uid, 'authorName': name, 'text': text, 'createdAt': FieldValue.serverTimestamp()});
  }

  Future<void> _report() async {
    final u = context.auth.user;
    if (u == null) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctl = TextEditingController();
        return AlertDialog(
          title: Text(ctx.tr('إبلاغ عن المنشور', 'Report this post')),
          content: TextField(
            controller: ctl,
            minLines: 2,
            maxLines: 4,
            maxLength: 400,
            decoration: InputDecoration(hintText: ctx.tr('سبب البلاغ (اختياري)', 'Reason (optional)')),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: Text(ctx.tr('إبلاغ', 'Report'))),
          ],
        );
      },
    );
    if (reason == null || !mounted) return;
    try {
      await FirebaseFirestore.instance.collection('reports').add({
        'kind': 'post',
        'targetPath': 'communityPosts/${widget.postId}',
        'reporterUid': u.uid,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => _msg = context.tr('سُجّل البلاغ. لا يوجد مراجع آلي بعد.', 'Report recorded. No automatic reviewer exists yet.'));
    } catch (_) {
      if (mounted) setState(() => _msg = _failText(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    final m = widget.data;
    final mine = context.auth.user?.uid == m['authorUid'];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('${m['authorName'] ?? ''}',
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(_when(context, m['createdAt']), style: t.bodySmall?.copyWith(color: c.muted)),
        ]),
        const SizedBox(height: 6),
        Text('${m['text'] ?? ''}', style: t.bodyMedium),
        const SizedBox(height: 8),
        Row(children: [
          TextButton(
              onPressed: () => setState(() => _open = !_open),
              child: Text(_open ? context.tr('إخفاء الردود', 'Hide replies') : context.tr('الردود', 'Replies'))),
          TextButton(onPressed: _report, child: Text(context.tr('إبلاغ', 'Report'))),
          if (mine)
            Text(context.tr('منشورك', 'Your post'), style: t.bodySmall?.copyWith(color: c.muted)),
        ]),
        if (_msg != null) Text(_msg!, style: t.bodySmall?.copyWith(color: c.goldText)),
        if (_open) _Replies(postId: widget.postId, onSend: _reply),
      ]),
    );
  }
}

class _Replies extends StatelessWidget {
  const _Replies({required this.postId, required this.onSend});
  final String postId;
  final Future<void> Function(String text) onSend;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('communityPosts')
            .doc(postId)
            .collection('replies')
            .orderBy('createdAt')
            .limit(100)
            .snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Text(context.tr('تعذّرت قراءة الردود.', 'Could not read the replies.'), style: t.bodySmall);
          }
          final docs = snap.data?.docs ?? const [];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final d in docs)
              Container(
                margin: const EdgeInsets.only(bottom: 6, left: 12, right: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: c.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${d.data()['authorName'] ?? ''}', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text('${d.data()['text'] ?? ''}', style: t.bodyMedium),
                ]),
              ),
          ]);
        },
      ),
      _Composer(hint: context.tr('اكتب رداً…', 'Write a reply…'), action: context.tr('رد', 'Reply'), onSend: onSend),
    ]);
  }
}

class _Room extends StatefulWidget {
  const _Room();
  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> {
  Future<void> _send(String text) async {
    final u = context.auth.user;
    if (u == null) throw StateError('no user');
    final name = (context.auth.account?.displayName ?? context.auth.published?.displayName) ?? u.email ?? '';
    await FirebaseFirestore.instance
        .collection('communityChat')
        .add({'authorUid': u.uid, 'authorName': name, 'text': text, 'createdAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (context.auth.user == null) {
      return Text(context.tr('سجّل الدخول للمشاركة في المحادثة.', 'Sign in to join the room.'), style: t.bodyMedium);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Composer(
          hint: context.tr('رسالة إلى كل الحاضرين…', 'A message to everyone in the room…'),
          action: context.tr('إرسال', 'Send'),
          onSend: _send),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('communityChat').orderBy('createdAt', descending: true).limit(100).snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Text(context.tr('تعذّرت قراءة المحادثة.', 'Could not read the room.'), style: t.bodyMedium);
          }
          final docs = snap.data?.docs ?? const [];
          if (docs.isEmpty) {
            return Text(context.tr('المحادثة فارغة. أول رسالة لك.', 'The room is empty. Your message can be the first.'),
                style: t.bodyMedium);
          }
          return Column(children: [
            for (final d in docs)
              ListTile(
                dense: true,
                title: Text('${d.data()['authorName'] ?? ''}', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                subtitle: Text('${d.data()['text'] ?? ''}', style: t.bodyMedium),
                trailing: Text(_when(context, d.data()['createdAt']), style: t.bodySmall),
              ),
          ]);
        },
      ),
    ]);
  }
}
