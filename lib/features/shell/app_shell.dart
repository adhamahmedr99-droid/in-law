import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/logo.dart';
import '../sections.dart';
import '../auth/auth_controller.dart';

const _phoneBreak = 700.0;
const _wideBreak = 1100.0;

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool? _expanded; // null until the user toggles; then it wins.

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final section = sectionForPath(widget.location);
    final phone = w < _phoneBreak;
    final expanded = _expanded ?? (w >= _wideBreak);

    final bindings = <ShortcutActivator, VoidCallback>{
      for (var i = 0; i < sections.length; i++)
        SingleActivator(_digits[i], alt: true): () => context.go(sections[i].path),
    };

    final body = Column(children: [
      _TopBar(
        phone: phone,
        onToggle: phone ? null : () => setState(() => _expanded = !expanded),
        expanded: expanded,
      ),
      Expanded(child: widget.child),
    ]);

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        autofocus: true,
        child: phone
            ? Scaffold(
                body: SafeArea(bottom: false, child: body),
                bottomNavigationBar: _PhoneNav(section: section),
              )
            : Scaffold(
                body: Row(children: [
                  _Sidebar(expanded: expanded, current: section),
                  Expanded(child: body),
                ]),
              ),
      ),
    );
  }
}

final _digits = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
  LogicalKeyboardKey.digit0,
];

class _TopBar extends StatelessWidget {
  const _TopBar({required this.phone, required this.onToggle, required this.expanded});
  final bool phone, expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.settings;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: phone ? 62 : 72,
      padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(children: [
        if (phone) ...[const LogoMark(size: 34), const SizedBox(width: 12)],
        if (onToggle != null)
          IconButton(
            tooltip: expanded ? context.tr('طي القائمة', 'Collapse menu') : context.tr('توسيع القائمة', 'Expand menu'),
            onPressed: onToggle,
            icon: const Icon(Icons.menu),
          ),
        Expanded(
          child: Text(context.tr('مساحة العمل القانونية', 'LEGAL WORKSPACE'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: c.muted,
                    letterSpacing: context.isAr ? 0 : 0.8,
                    fontWeight: FontWeight.w700,
                  )),
        ),
        TextButton(
          onPressed: () => s.setLang(context.isAr ? 'en' : 'ar'),
          child: Text(context.isAr ? 'EN' : 'عربي',
              style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
        ),
        IconButton(
          tooltip: dark ? context.tr('المظهر الفاتح', 'Light mode') : context.tr('المظهر الداكن', 'Dark mode'),
          onPressed: () => s.setTheme(dark ? ThemeMode.light : ThemeMode.dark),
          icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
        ),
        IconButton(
          tooltip: context.auth.user == null ? context.tr('تسجيل الدخول', 'Sign in') : context.tr('حسابي', 'My account'),
          onPressed: () => context.go('/profile'),
          icon: Icon(context.auth.user == null ? Icons.person_outline : Icons.account_circle),
        ),
        IconButton(
          tooltip: context.tr('الإشعارات', 'Notifications'),
          onPressed: () => context.go('/notifications'),
          icon: const Icon(Icons.notifications_none),
        ),
      ]),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.expanded, required this.current});
  final bool expanded;
  final AppSection current;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dur = context.reduceMotion ? Duration.zero : const Duration(milliseconds: 240);
    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      width: expanded ? 284 : 78,
      decoration: BoxDecoration(
        color: c.surface,
        border: BorderDirectional(end: BorderSide(color: c.border)),
      ),
      child: ClipRect(
        child: Column(children: [
          SizedBox(
            // Matches the top bar height so the mark lines up with the top bar row.
            height: 72,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 17),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: expanded ? const BrandLockup(size: 40) : const LogoMark(size: 42),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final s in sections)
                  _SideItem(section: s, selected: s.id == current.id, expanded: expanded),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _SideItem extends StatefulWidget {
  const _SideItem({required this.section, required this.selected, required this.expanded});
  final AppSection section;
  final bool selected, expanded;

  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hover = false, _focus = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final sel = widget.selected;
    final lit = _hover || _focus;
    final label = widget.section.title.of(context);
    final dur = context.reduceMotion ? Duration.zero : const Duration(milliseconds: 160);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: widget.expanded ? '' : label,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
              context.go(widget.section.path);
              return null;
            }),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go(widget.section.path),
            child: AnimatedContainer(
              duration: dur,
              height: 48,
              padding: EdgeInsets.symmetric(horizontal: widget.expanded ? 15 : 13),
              decoration: BoxDecoration(
                color: sel
                    ? c.gold.withValues(alpha: 0.22)
                    : lit
                        ? c.surfaceAlt
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _focus ? c.gold : Colors.transparent),
              ),
              child: Row(children: [
                Icon(widget.section.icon, size: 22, color: sel ? c.goldText : c.text),
                // The gap collapses with the sidebar so the icon alone fits in the
                // 78px rail without a horizontal overflow.
                AnimatedContainer(
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  width: widget.expanded ? 14 : 0,
                ),
                Expanded(
                  child: AnimatedOpacity(
                    duration: dur,
                    opacity: widget.expanded ? 1 : 0,
                    child: Text(label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(fontWeight: sel ? FontWeight.w600 : FontWeight.w500)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneNav extends StatelessWidget {
  const _PhoneNav({required this.section});
  final AppSection section;

  static const _main = ['dashboard', 'community', 'messages', 'library'];

  @override
  Widget build(BuildContext context) {
    final byId = {for (final s in sections) s.id: s};
    final idx = _main.indexOf(section.id);
    return NavigationBar(
      height: 72,
      selectedIndex: idx < 0 ? 4 : idx,
      onDestinationSelected: (i) {
        if (i < 4) {
          context.go(byId[_main[i]]!.path);
        } else {
          _showMore(context);
        }
      },
      destinations: [
        for (final id in _main)
          NavigationDestination(
              icon: Icon(byId[id]!.icon),
              label: _short(context, id)),
        NavigationDestination(icon: const Icon(Icons.apps), label: context.tr('المزيد', 'More')),
      ],
    );
  }

  String _short(BuildContext context, String id) {
    switch (id) {
      case 'dashboard':
        return context.tr('الرئيسية', 'Home');
      case 'community':
        return context.tr('المجتمع', 'Community');
      case 'messages':
        return context.tr('الرسائل', 'Messages');
      default:
        return context.tr('المكتبة', 'Library');
    }
  }

  void _showMore(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.c.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          children: [
            for (final s in sections)
              ListTile(
                minTileHeight: 52,
                leading: Icon(s.icon, color: s.id == section.id ? ctx.c.goldText : ctx.c.text),
                title: Text(s.title.of(ctx), style: Theme.of(ctx).textTheme.titleSmall),
                selected: s.id == section.id,
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.go(s.path);
                },
              ),
          ],
        ),
      ),
    );
  }
}
