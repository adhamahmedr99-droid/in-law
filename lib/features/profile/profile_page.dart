import 'package:flutter/material.dart';

import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_controller.dart';
import 'media_card.dart';

Widget _card(BuildContext context, {required List<Widget> children}) {
  final c = context.c;
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: c.border),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.error = false});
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
        Icon(error ? Icons.error_outline : Icons.info_outline, size: 18, color: error ? const Color(0xFFC0392B) : c.goldText),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ]),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final title = context.tr('ملفي المهني', 'My Professional Profile');
    if (a.state == BackendState.starting) {
      return PageFrame(title: title, children: [
        _card(context, children: [
          Row(children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Text(context.tr('جارٍ الاتصال بخدمة الحسابات…', 'Connecting to the account service…')),
          ]),
        ]),
      ]);
    }
    if (a.state == BackendState.failed) {
      return PageFrame(title: title, children: [
        _Notice(
            context.tr('تعذر الاتصال بخدمة الحسابات. تحقق من الإنترنت وأعد تحميل الصفحة. لن تعمل الحسابات حتى ينجح الاتصال.',
                'Could not reach the account service. Check your connection and reload the page. Accounts will not work until it connects.'),
            error: true),
      ]);
    }
    if (a.user == null) {
      return PageFrame(
        title: title,
        subtitle: context.tr('أنشئ حساباً أو سجّل الدخول.', 'Create an account or sign in.'),
        children: const [_SignInCard()],
      );
    }
    return PageFrame(
      title: title,
      subtitle: a.user!.email,
      children: [
        const MediaCard(),
        _AccountCard(key: ValueKey('acc-${a.user!.uid}-${a.accountLoaded}-${a.account?.displayName}')),
        if (a.account != null) _PublicCard(key: ValueKey('pub-${a.published?.headline}-${a.published != null}')),
        _DangerCard(),
      ],
    );
  }
}

class _SignInCard extends StatefulWidget {
  const _SignInCard();
  @override
  State<_SignInCard> createState() => _SignInCardState();
}

class _SignInCardState extends State<_SignInCard> {
  bool signUp = false, busy = false;
  AccountType type = AccountType.lawyer;
  final name = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
  String? error, info;

  Future<void> _go(Future<void> Function() f) async {
    setState(() {
      busy = true;
      error = null;
      info = null;
    });
    try {
      await f();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => error = e.of(context.isAr));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final t = Theme.of(context).textTheme;
    return _card(context, children: [
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(context.tr('تسجيل الدخول', 'Sign in'))),
          ButtonSegment(value: true, label: Text(context.tr('حساب جديد', 'Create account'))),
        ],
        selected: {signUp},
        onSelectionChanged: busy ? null : (v) => setState(() => signUp = v.first),
      ),
      const SizedBox(height: 16),
      AutofillGroup(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (signUp) ...[
            Text(context.tr('نوع الحساب', 'Account type'), style: t.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<AccountType>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: AccountType.lawyer, label: Text(context.tr('محامٍ', 'Lawyer'))),
                ButtonSegment(value: AccountType.student, label: Text(context.tr('طالب حقوق', 'Law student'))),
              ],
              selected: {type},
              onSelectionChanged: busy ? null : (v) => setState(() => type = v.first),
            ),
            const SizedBox(height: 6),
            Text(
                context.tr('هذا ما تعلنه عن نفسك. لا يعني توثيقاً. التوثيق المهني منفصل ولم يُبنَ بعد.',
                    'This is what you say about yourself. It is not verification. Professional verification is separate and not built yet.'),
                style: t.bodySmall),
            const SizedBox(height: 14),
            TextField(
              controller: name,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(labelText: context.tr('الاسم الكامل', 'Full name')),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: context.tr('البريد الإلكتروني', 'Email')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: pass,
            obscureText: true,
            autofillHints: [signUp ? AutofillHints.newPassword : AutofillHints.password],
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
                labelText: context.tr('كلمة المرور', 'Password'),
                helperText: signUp ? context.tr('8 أحرف على الأقل', 'At least 8 characters') : null),
            onSubmitted: (_) => busy ? null : _submit(a),
          ),
        ]),
      ),
      if (error != null) ...[const SizedBox(height: 12), _Notice(error!, error: true)],
      if (info != null) ...[const SizedBox(height: 12), _Notice(info!)],
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        FilledButton(
          onPressed: busy ? null : () => _submit(a),
          child: Text(busy
              ? context.tr('لحظة…', 'Working…')
              : signUp
                  ? context.tr('إنشاء الحساب', 'Create account')
                  : context.tr('دخول', 'Sign in')),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => _go(a.signInWithGoogle),
          icon: const Icon(Icons.login, size: 18),
          label: Text(context.tr('المتابعة بحساب جوجل', 'Continue with Google')),
        ),
        if (!signUp)
          TextButton(
            onPressed: busy
                ? null
                : () => _go(() async {
                      if (email.text.trim().isEmpty) {
                        throw AuthFailure('اكتب بريدك أولاً.', 'Type your email first.');
                      }
                      await a.resetPassword(email.text);
                      if (mounted) {
                        setState(() => info = context.tr('إن كان البريد مسجلاً سنرسل رابط إعادة التعيين.',
                            'If that email is registered, a reset link is on its way.'));
                      }
                    }),
            child: Text(context.tr('نسيت كلمة المرور؟', 'Forgot password?')),
          ),
      ]),
      if (signUp) ...[
        const SizedBox(height: 10),
        Text(
            context.tr('بعد الدخول بجوجل لأول مرة ستختار نوع الحساب وتكمل بياناتك.',
                'After your first Google sign-in you pick the account type and finish your details.'),
            style: t.bodySmall),
      ],
    ]);
  }

  Future<void> _submit(AuthController a) => _go(() async {
        if (email.text.trim().isEmpty || pass.text.isEmpty) {
          throw AuthFailure('اكتب البريد وكلمة المرور.', 'Enter your email and password.');
        }
        if (signUp) {
          if (name.text.trim().length < 2) throw AuthFailure('اكتب اسمك الكامل.', 'Enter your full name.');
          if (pass.text.length < 8) {
            throw AuthFailure('كلمة المرور أقل من 8 أحرف.', 'Password is shorter than 8 characters.');
          }
          await a.signUp(email: email.text, password: pass.text, name: name.text, type: type);
        } else {
          await a.signIn(email.text, pass.text);
        }
      });

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }
}

class _AccountCard extends StatefulWidget {
  const _AccountCard({super.key});
  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  late final name = TextEditingController(text: context.auth.account?.displayName ?? context.auth.user?.displayName ?? '');
  late final phone = TextEditingController(text: context.auth.account?.phone ?? '');
  late AccountType type = context.auth.account?.accountType ?? AccountType.lawyer;
  bool busy = false;
  String? error, ok;

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final t = Theme.of(context).textTheme;
    final missing = a.accountLoaded && a.account == null;
    return _card(context, children: [
      Row(children: [
        Expanded(child: Text(context.tr('بيانات الحساب (خاصة بك)', 'Account details (private to you)'), style: t.titleMedium)),
        StatusChip(label: context.tr('غير موثّق', 'Not verified')),
      ]),
      const SizedBox(height: 6),
      Text(
          context.tr('هذه البيانات لا يراها أحد غيرك. لا شيء منها يظهر للآخرين إلا إذا نشرت ملفاً عاماً بنفسك.',
              'Nobody else can see these. None of it is shown to others unless you publish a public profile yourself.'),
          style: t.bodySmall),
      const SizedBox(height: 12),
      if (!a.accountLoaded)
        _Notice(context.tr('تعذر تحميل بيانات حسابك الآن. لم يُغيَّر شيء. أعد المحاولة.',
            'Could not load your account details right now. Nothing was changed. Try again.'), error: true)
      else if (missing)
        _Notice(context.tr('حسابك ينقصه نوع الحساب والاسم. أكملهما ثم احفظ.',
            'Your account is missing its type and name. Fill them in and save.')),
      const SizedBox(height: 12),
      if (a.user!.emailVerified == false)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
            Text(context.tr('البريد لم يُؤكَّد بعد.', 'Your email is not confirmed yet.'), style: t.bodySmall),
            TextButton(
              onPressed: () async {
                try {
                  await a.resendVerification();
                  if (mounted) setState(() => ok = context.tr('أُرسل رابط التأكيد.', 'Confirmation link sent.'));
                } on AuthFailure catch (e) {
                  if (mounted) setState(() => error = e.of(context.isAr));
                }
              },
              child: Text(context.tr('أعد إرسال رابط التأكيد', 'Resend confirmation link')),
            ),
          ]),
        ),
      SegmentedButton<AccountType>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: AccountType.lawyer, label: Text(context.tr('محامٍ', 'Lawyer'))),
          ButtonSegment(value: AccountType.student, label: Text(context.tr('طالب حقوق', 'Law student'))),
        ],
        selected: {type},
        onSelectionChanged: busy ? null : (v) => setState(() => type = v.first),
      ),
      const SizedBox(height: 6),
      Text(context.tr('نوع الحساب إعلان منك، وليس توثيقاً.', 'Account type is your own statement, not verification.'),
          style: t.bodySmall),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: InputDecoration(labelText: context.tr('الاسم الكامل', 'Full name'))),
      const SizedBox(height: 12),
      TextField(
        controller: phone,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(labelText: context.tr('الهاتف (خاص، اختياري)', 'Phone (private, optional)')),
      ),
      if (error != null) ...[const SizedBox(height: 12), _Notice(error!, error: true)],
      if (ok != null) ...[const SizedBox(height: 12), _Notice(ok!)],
      const SizedBox(height: 14),
      Wrap(spacing: 10, children: [
        FilledButton(
          onPressed: busy || !a.accountLoaded
              ? null
              : () async {
                  if (name.text.trim().length < 2) {
                    setState(() => error = context.tr('اكتب اسمك الكامل.', 'Enter your full name.'));
                    return;
                  }
                  setState(() {
                    busy = true;
                    error = null;
                    ok = null;
                  });
                  try {
                    await a.saveAccount(name: name.text, type: type, phone: phone.text);
                    if (mounted) setState(() => ok = context.tr('تم الحفظ.', 'Saved.'));
                  } on AuthFailure catch (e) {
                    if (mounted) setState(() => error = e.of(context.isAr));
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(busy ? context.tr('جارٍ الحفظ…', 'Saving…') : context.tr('حفظ', 'Save')),
        ),
        if (!a.accountLoaded)
          OutlinedButton(onPressed: a.reloadRecords, child: Text(context.tr('أعد المحاولة', 'Try again'))),
        OutlinedButton(onPressed: () => a.signOut(), child: Text(context.tr('تسجيل الخروج', 'Sign out'))),
      ]),
    ]);
  }
}

class _PublicCard extends StatefulWidget {
  const _PublicCard({super.key});
  @override
  State<_PublicCard> createState() => _PublicCardState();
}

class _PublicCardState extends State<_PublicCard> {
  late final p = context.auth.published;
  late final headline = TextEditingController(text: p?.headline ?? '');
  late final gov = TextEditingController(text: p?.governorate ?? '');
  late final spec = TextEditingController(text: p?.specialization ?? '');
  late final bio = TextEditingController(text: p?.bio ?? '');
  bool busy = false;
  String? error, ok;

  Future<void> _do(Future<void> Function() f, String done) async {
    setState(() {
      busy = true;
      error = null;
      ok = null;
    });
    try {
      await f();
      if (mounted) setState(() => ok = done);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => error = e.of(context.isAr));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final t = Theme.of(context).textTheme;
    final live = a.published != null;
    return _card(context, children: [
      Row(children: [
        Expanded(child: Text(context.tr('الملف العام', 'Public profile'), style: t.titleMedium)),
        StatusChip(label: live ? context.tr('منشور', 'Published') : context.tr('غير منشور', 'Not published'), live: live),
      ]),
      const SizedBox(height: 6),
      Text(
          context.tr(
              'لا يظهر شيء للآخرين حتى تضغط «نشر». يظهر فقط: اسمك ونوع حسابك (غير موثّق) وما تكتبه هنا. لا يظهر بريدك ولا هاتفك. يراه المسجلون في التطبيق فقط.',
              'Nothing is shown to others until you press Publish. Only your name, your account type (not verified) and what you write here are shown. Never your email or phone. Only signed-in members can see it.'),
          style: t.bodySmall),
      const SizedBox(height: 12),
      TextField(controller: headline, maxLength: 120, decoration: InputDecoration(labelText: context.tr('عنوان مهني قصير', 'Short headline'))),
      TextField(controller: spec, maxLength: 80, decoration: InputDecoration(labelText: context.tr('التخصص', 'Specialization'))),
      TextField(controller: gov, maxLength: 40, decoration: InputDecoration(labelText: context.tr('المحافظة', 'Governorate'))),
      TextField(
          controller: bio,
          maxLength: 600,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(labelText: context.tr('نبذة', 'About'))),
      if (error != null) ...[const SizedBox(height: 8), _Notice(error!, error: true)],
      if (ok != null) ...[const SizedBox(height: 8), _Notice(ok!)],
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        FilledButton(
          onPressed: busy
              ? null
              : () => _do(
                  () => a.publish(headline: headline.text, governorate: gov.text, specialization: spec.text, bio: bio.text),
                  live ? context.tr('تم تحديث ملفك العام.', 'Public profile updated.') : context.tr('تم نشر ملفك العام.', 'Public profile published.')),
          child: Text(live ? context.tr('تحديث الملف المنشور', 'Update published profile') : context.tr('نشر', 'Publish')),
        ),
        if (live)
          OutlinedButton(
            onPressed: busy ? null : () => _do(a.unpublish, context.tr('أُزيل ملفك العام.', 'Public profile removed.')),
            child: Text(context.tr('إلغاء النشر', 'Unpublish')),
          ),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        const Icon(Icons.cloud_off_outlined, size: 18),
        const SizedBox(width: 8),
        Expanded(
            child: Text(
                context.tr('صورتك وصورة الغلاف متاحتان أعلاه. رفع الملفات والمستندات (السيرة الذاتية وغيرها) ما زال يحتاج تخزين ملفات مدفوعاً ولم يُفعَّل بعد.',
                    'Your photo and cover are available above. Uploading files and documents (a CV and the like) still needs paid file storage and is not switched on yet.'),
                style: t.bodySmall)),
      ]),
    ]);
  }
}

class _DangerCard extends StatefulWidget {
  @override
  State<_DangerCard> createState() => _DangerCardState();
}

class _DangerCardState extends State<_DangerCard> {
  bool busy = false;
  String? error;

  @override
  Widget build(BuildContext context) {
    final a = context.auth;
    final t = Theme.of(context).textTheme;
    return _card(context, children: [
      Text(context.tr('حذف الحساب', 'Delete account'), style: t.titleMedium),
      const SizedBox(height: 6),
      Text(
          context.tr('يحذف ملفك العام وبيانات حسابك وتسجيل الدخول نهائياً. لا يمكن التراجع. إن مضى وقت على دخولك سنطلب منك الدخول مجدداً أولاً.',
              'Permanently deletes your public profile, your account details and your sign-in. This cannot be undone. If you signed in a while ago you will be asked to sign in again first.'),
          style: t.bodySmall),
      if (error != null) ...[const SizedBox(height: 10), _Notice(error!, error: true)],
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: busy
            ? null
            : () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(ctx.tr('حذف الحساب نهائياً؟', 'Delete your account for good?')),
                    content: Text(ctx.tr('سيُحذف كل شيء مرتبط بحسابك ولا يمكن استرجاعه.', 'Everything tied to your account is deleted and cannot be recovered.')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('إلغاء', 'Cancel'))),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('احذف', 'Delete'))),
                    ],
                  ),
                );
                if (yes != true) return;
                setState(() {
                  busy = true;
                  error = null;
                });
                try {
                  await a.deleteAccountAndData();
                } on AuthFailure catch (e) {
                  if (mounted) setState(() => error = e.of(context.isAr));
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(busy ? context.tr('جارٍ الحذف…', 'Deleting…') : context.tr('حذف حسابي', 'Delete my account')),
      ),
    ]);
  }
}
