import 'package:flutter/material.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'avatar.dart';
import 'image_pick.dart';

/// Profile photo and cover image for the signed-in member. Both are optional,
/// both can be changed or removed, and both are resized in the browser before
/// they are saved (see profile_media.dart for where the bytes end up).
class MediaCard extends StatefulWidget {
  const MediaCard({super.key});
  @override
  State<MediaCard> createState() => _MediaCardState();
}

class _MediaCardState extends State<MediaCard> {
  // null, 'photo', 'photoSave', 'cover', 'coverSave', 'removePhoto', 'removeCover'
  String? busy;
  String? error, ok;

  bool get _working => busy != null;

  String _msg(BuildContext context, Object e) {
    if (e is AuthFailure) return e.of(context.isAr);
    final s = e.toString();
    if (s.contains('too-large-source')) {
      return context.tr('الصورة أكبر من 12 ميجابايت. اختر صورة أصغر.', 'That picture is larger than 12 MB. Pick a smaller one.');
    }
    if (s.contains('not-an-image')) {
      return context.tr('هذا الملف ليس صورة.', 'That file is not a picture.');
    }
    if (s.contains('decode-failed')) {
      return context.tr('تعذر قراءة الصورة. جرّب صورة أخرى (JPG أو PNG).', 'Could not read that picture. Try another one (JPG or PNG).');
    }
    if (s.contains('too-large-after-resize')) {
      return context.tr('الصورة ما زالت كبيرة بعد الضغط. اختر صورة أبسط.', 'The picture is still too large after compression. Pick a simpler one.');
    }
    if (s.contains('not-supported')) {
      return context.tr('اختيار الصور غير متاح في هذه النسخة.', 'Choosing pictures is not available in this build.');
    }
    return context.tr('لم تُحفظ الصورة. حاول مرة أخرى.', 'The picture was not saved. Try again.');
  }

  Future<void> _pick({required bool cover}) async {
    final a = context.auth;
    setState(() {
      busy = cover ? 'cover' : 'photo';
      error = null;
      ok = null;
    });
    try {
      final picked = await pickAndResizeImage(
        maxWidth: cover ? 1400 : 400,
        maxHeight: cover ? 520 : 400,
        maxChars: cover ? 420000 : 240000,
      );
      if (picked == null) {
        if (mounted) setState(() => busy = null);
        return;
      }
      if (mounted) setState(() => busy = cover ? 'coverSave' : 'photoSave');
      if (cover) {
        await a.saveCover(picked.base64);
      } else {
        await a.savePhoto(picked.base64);
      }
      if (mounted) setState(() => ok = context.tr('تم حفظ الصورة.', 'Picture saved.'));
    } catch (e) {
      if (mounted) setState(() => error = _msg(context, e));
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> _remove({required bool cover}) async {
    final a = context.auth;
    setState(() {
      busy = cover ? 'removeCover' : 'removePhoto';
      error = null;
      ok = null;
    });
    try {
      if (cover) {
        await a.removeCover();
      } else {
        await a.removePhoto();
      }
      if (mounted) setState(() => ok = context.tr('أُزيلت الصورة.', 'Picture removed.'));
    } catch (e) {
      if (mounted) setState(() => error = _msg(context, e));
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final t = Theme.of(context).textTheme;
    final c = context.c;
    final media = a.media;
    final name = a.account?.displayName ?? a.user?.displayName ?? '';
    final coverBytes = media?.coverBytes;
    final photoBytes = media?.photoBytes;

    final progress = switch (busy) {
      'photo' || 'cover' => context.tr('جارٍ تجهيز الصورة في متصفحك…', 'Preparing the picture in your browser…'),
      'photoSave' || 'coverSave' => context.tr('جارٍ الحفظ…', 'Saving…'),
      'removePhoto' || 'removeCover' => context.tr('جارٍ الإزالة…', 'Removing…'),
      _ => null,
    };

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, box) {
          final h = (box.maxWidth / 3).clamp(150.0, 240.0);
          return Stack(children: [
            SizedBox(
              height: h,
              width: double.infinity,
              child: coverBytes != null
                  ? Image.memory(coverBytes,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => _CoverPlaceholder(height: h))
                  : _CoverPlaceholder(height: h),
            ),
            Positioned(
              left: 20,
              bottom: 12,
              child: MemberAvatar(name: name, bytes: photoBytes, size: 96, borderColor: c.surface),
            ),
          ]);
        }),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(context.tr('الصورة والغلاف', 'Photo and cover'), style: t.titleMedium)),
              if (media == null) StatusChip(label: context.tr('لا صور بعد', 'No pictures yet')),
            ]),
            const SizedBox(height: 6),
            Text(
                context.tr(
                    'صورتك وصورة الغلاف اختياريتان. تُصغَّر الصورة داخل متصفحك قبل الحفظ (حتى 12 ميجابايت للملف الأصلي). يراها الأعضاء المسجلون فقط، وتظهر في الدليل بعد نشر ملفك العام.',
                    'Your photo and cover are optional. The picture is resized inside your browser before it is saved (original file up to 12 MB). Only signed-in members see it, and it appears in the directory once your public profile is published.'),
                style: t.bodySmall),
            if (progress != null) ...[
              const SizedBox(height: 14),
              Row(children: [
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Text(progress, style: t.bodySmall),
              ]),
              const SizedBox(height: 8),
              const ClipRRect(child: LinearProgressIndicator(minHeight: 4)),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              _NoticeLine(text: error!, error: true),
            ],
            if (ok != null) ...[
              const SizedBox(height: 12),
              _NoticeLine(text: ok!),
            ],
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              FilledButton.tonalIcon(
                onPressed: _working ? null : () => _pick(cover: false),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: Text(photoBytes != null
                    ? context.tr('تغيير صورة الملف', 'Change profile photo')
                    : context.tr('أضف صورة ملف', 'Add a profile photo')),
              ),
              OutlinedButton.icon(
                onPressed: _working ? null : () => _pick(cover: true),
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(coverBytes != null
                    ? context.tr('تغيير صورة الغلاف', 'Change cover')
                    : context.tr('أضف صورة غلاف', 'Add a cover image')),
              ),
              if (photoBytes != null)
                TextButton(
                  onPressed: _working ? null : () => _remove(cover: false),
                  child: Text(context.tr('إزالة صورة الملف', 'Remove photo')),
                ),
              if (coverBytes != null)
                TextButton(
                  onPressed: _working ? null : () => _remove(cover: true),
                  child: Text(context.tr('إزالة الغلاف', 'Remove cover')),
                ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder({required this.height});
  final double height;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [c.hero, c.gold.withValues(alpha: 0.45)],
        ),
      ),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.landscape_outlined, size: 30, color: c.onHero.withValues(alpha: 0.7)),
          const SizedBox(height: 6),
          Text(context.tr('لا توجد صورة غلاف بعد', 'No cover image yet'),
              style: TextStyle(color: c.onHero.withValues(alpha: 0.85), fontSize: 12)),
        ]),
      ),
    );
  }
}

class _NoticeLine extends StatelessWidget {
  const _NoticeLine({required this.text, this.error = false});
  final String text;
  final bool error;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? const Color(0x22C0392B) : c.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: error ? const Color(0xFFC0392B) : c.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            size: 18, color: error ? const Color(0xFFC0392B) : c.goldText),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ]),
    );
  }
}
