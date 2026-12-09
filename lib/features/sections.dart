import 'package:flutter/material.dart';
import '../core/settings/settings.dart';

enum SectionStatus { live, notBuilt }

class AppSection {
  const AppSection({
    required this.id,
    required this.path,
    required this.icon,
    required this.title,
    required this.summary,
    required this.phase,
    required this.status,
    this.planned = const [],
    this.needs = const [],
  });
  final String id, path;
  final IconData icon;
  final T title, summary;
  final int phase;
  final SectionStatus status;
  final List<T> planned, needs;
}

const _needAuth = T('مشروع Firebase مع تسجيل الدخول (جاري إنشاؤه، لم يُربط بهذا الإصدار بعد)',
    'A Firebase project with sign-in (being created, not connected to this build yet)');
const _needRules = T('قواعد أمان Firestore تُكتب وتُختبر قبل أي بيانات حقيقية',
    'Firestore security rules written and tested before any real data');
const _needFunctions = T(
    'Cloud Functions للتحقق من جهة الخادم. تتطلب خطة Blaze في Firebase (بطاقة مسجلة، مع حد مجاني)',
    'Cloud Functions for server-side checks. These need the Firebase Blaze plan (a card on file, with a free allowance)');
const _needStorage = T('Cloud Storage بقواعد خاصة للملفات', 'Cloud Storage with private rules for files');

const sections = <AppSection>[
  AppSection(
    id: 'dashboard',
    path: '/',
    icon: Icons.dashboard_outlined,
    title: T('لوحة المتابعة', 'Dashboard'),
    summary: T('نظرة واحدة على ما يهمك اليوم.', 'One view of what matters today.'),
    phase: 1,
    status: SectionStatus.live,
  ),
  AppSection(
    id: 'directory',
    path: '/directory',
    icon: Icons.groups_2_outlined,
    title: T('دليل المحامين', 'Lawyers Directory'),
    summary: T('ابحث بالاسم أو التخصص أو المحافظة بين من نشروا ملفاتهم.',
        'Search by name, specialization or governorate among members who published a profile.'),
    phase: 1,
    status: SectionStatus.live,
    planned: [
      T('بحث بالتخصص والمحافظة وسنوات الخبرة', 'Search by specialization, governorate and experience'),
      T('ملف عام لكل محامٍ برابط خاص به', 'A public profile for every lawyer with its own link'),
      T('متابعة المحامين وإرسال رسالة خاصة', 'Follow lawyers and send a private message'),
      T('التحكم في ما يظهر من بياناتك', 'Control which of your details are visible'),
    ],
    needs: [_needAuth, _needRules],
  ),
  AppSection(
    id: 'community',
    path: '/community',
    icon: Icons.forum_outlined,
    title: T('المجتمع القانوني', 'Legal Community'),
    summary: T('نقاشات مهنية ومحادثة جماعية للمحامين المسجلين.',
        'Professional discussions and group chat for registered lawyers.'),
    phase: 2,
    status: SectionStatus.live,
    planned: [
      T('فحص المحتوى المسيء من جهة الخادم باللغة العربية (يحتاج Cloud Functions)',
          'Server-side Arabic abuse moderation (needs Cloud Functions)'),
      T('مراجعة البلاغات وحظر المخالفين من لوحة المشرف', 'Reviewing reports and blocking offenders from the admin dashboard'),
      T('مرفقات وإشارات داخل المناقشات', 'Attachments and mentions inside discussions'),
    ],
    needs: [_needAuth, _needRules, _needFunctions],
  ),
  AppSection(
    id: 'messages',
    path: '/messages',
    icon: Icons.mail_outline,
    title: T('الرسائل الخاصة', 'Private Messages'),
    summary: T('محادثات مباشرة بين المحامين.', 'Direct conversations between lawyers.'),
    phase: 2,
    status: SectionStatus.live,
    planned: [
      T('ملفات مرفقة داخل المحادثة (تحتاج Cloud Storage)', 'File attachments inside a conversation (needs Cloud Storage)'),
      T('إشارة القراءة وعدّاد غير المقروء على كل محادثة', 'Read receipts and an unread counter per conversation'),
      T('بحث في نص المحادثات', 'Search inside conversation text'),
    ],
    needs: [_needAuth, _needRules, _needStorage],
  ),
  AppSection(
    id: 'careers',
    path: '/careers',
    icon: Icons.work_outline,
    title: T('الوظائف والمسارات المهنية', 'Legal Careers'),
    summary: T('وظائف وتدريب في المهنة القانونية.', 'Jobs and training in the legal profession.'),
    phase: 3,
    status: SectionStatus.live,
    planned: [
      T('رفع السيرة الذاتية كملف (PDF أو DOCX) يحتاج Cloud Storage على خطة Blaze',
          'Uploading a CV file (PDF or DOCX) needs Cloud Storage on the Blaze plan'),
      T('تتبع حالة الطلب من صاحب الوظيفة', 'Application status tracked by the job poster'),
      T('بحث وتصفية بحسب المحافظة ونوع العمل', 'Search and filters by governorate and work type'),
    ],
    needs: [_needAuth, _needRules, _needStorage, _needFunctions],
  ),
  AppSection(
    id: 'library',
    path: '/library',
    icon: Icons.menu_book_outlined,
    title: T('المكتبة القانونية', 'Legal Library'),
    summary: T('الأوراق القانونية وتتبع الأتعاب.', 'Legal papers and fee tracking.'),
    phase: 4,
    status: SectionStatus.live,
  ),
  AppSection(
    id: 'profile',
    path: '/profile',
    icon: Icons.badge_outlined,
    title: T('ملفي المهني', 'My Professional Profile'),
    summary: T('هويتك المهنية كما يراها زملاؤك.', 'Your professional identity as colleagues see it.'),
    phase: 1,
    status: SectionStatus.live,
    planned: [
      T('التخصصات والخبرة والمؤهلات والمنشورات', 'Specializations, experience, qualifications and publications'),
      T('تسجيل منفصل للمحامين وطلبة الحقوق', 'Separate sign-up for lawyers and law students'),
      T('توثيق المؤهل المهني بمراجعة إدارية', 'Professional credentials verified by an administrator'),
    ],
    needs: [_needAuth, _needRules, _needStorage],
  ),
  AppSection(
    id: 'subscriptions',
    path: '/subscriptions',
    icon: Icons.workspace_premium_outlined,
    title: T('الاشتراكات', 'Subscriptions'),
    summary: T('باقات يحددها مالك المنصة لاحقاً.', 'Packages the platform owner defines later.'),
    phase: 3,
    status: SectionStatus.notBuilt,
    planned: [
      T('باقات بأسماء وأسعار ومدد تحددها الإدارة', 'Packages with names, prices and durations set by the admin'),
      T('الشارة الزرقاء تظهر من الخادم فقط عند اشتراك فعال', 'The blue badge is set by the server only for an active subscription'),
      T('الاشتراك وحده ليس إثباتاً للمؤهل القانوني', 'A subscription alone is never proof of legal qualification'),
    ],
    needs: [
      _needAuth,
      _needFunctions,
      T('مزوّد دفع يُختار لاحقاً. لا تُحفظ بيانات البطاقات في قاعدة البيانات',
          'A payment provider, chosen later. Card details are never stored in the database'),
    ],
  ),
  AppSection(
    id: 'notifications',
    path: '/notifications',
    icon: Icons.notifications_none,
    title: T('الإشعارات', 'Notifications'),
    summary: T('تنبيهات قليلة ومفيدة تضبطها بنفسك.', 'A few useful alerts that you configure.'),
    phase: 2,
    status: SectionStatus.notBuilt,
    planned: [
      T('رسائل جديدة ومتابعون وطلبات توظيف ومواعيد', 'New messages, followers, applications and appointments'),
      T('تفضيلات لكل نوع من الإشعارات', 'Preferences for each type of notification'),
    ],
    needs: [_needAuth, _needRules, _needFunctions],
  ),
  AppSection(
    id: 'settings',
    path: '/settings',
    icon: Icons.settings_outlined,
    title: T('الإعدادات', 'Settings'),
    summary: T('المظهر واللغة والحركة.', 'Appearance, language and motion.'),
    phase: 1,
    status: SectionStatus.live,
  ),
];

AppSection sectionForPath(String path) {
  for (final s in sections.skip(1)) {
    if (path == s.path || path.startsWith('${s.path}/')) return s;
  }
  return sections.first;
}
