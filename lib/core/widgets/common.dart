import 'package:flutter/material.dart';
import '../settings/settings.dart';
import '../theme/app_theme.dart';

/// Card with hover, keyboard focus and pressed feedback.
class HoverCard extends StatefulWidget {
  const HoverCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hover = false, _focus = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final reduce = context.reduceMotion;
    final active = (_hover || _focus) && widget.onTap != null;
    final dur = reduce ? Duration.zero : const Duration(milliseconds: 180);
    return FocusableActionDetector(
      enabled: widget.onTap != null,
      mouseCursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap?.call();
          return null;
        }),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedScale(
          scale: (_down && !reduce) ? 0.985 : 1,
          duration: dur,
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, (active && !reduce) ? -2 : 0, 0),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: active ? c.gold : c.border, width: active ? 1.4 : 1),
              boxShadow: active
                  ? [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 8))]
                  : const [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Soft fade and slide on first show. Skipped when motion is reduced.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
      ),
      child: child,
    );
  }
}

/// Loading skeleton; static when motion is reduced.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = 8});
  final double? width;
  final double height, radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _ctl.stop();
    } else if (!_ctl.isAnimating) {
      _ctl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AnimatedBuilder(
      animation: _ctl,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: c.surfaceAlt.withValues(alpha: context.reduceMotion ? 0.8 : 0.5 + 0.5 * _ctl.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.live = false});
  final String label;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 3, 10, 3),
      decoration: BoxDecoration(
        color: live ? c.gold : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: live ? c.gold : c.border),
      ),
      child: Text(label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: live ? c.onGold : c.muted, fontWeight: FontWeight.w600)),
    );
  }
}

/// Standard page frame: centered, max width, responsive padding, staggered entrance.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, this.subtitle, required this.children});
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w < 700 ? 16.0 : (w < 1100 ? 24.0 : 36.0);
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeSlideIn(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: w < 700 ? t.headlineMedium : t.headlineMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(subtitle!, style: t.bodyLarge?.copyWith(color: context.c.muted)),
                    ],
                  ]),
                ),
                const SizedBox(height: 22),
                for (var i = 0; i < children.length; i++)
                  FadeSlideIn(
                    index: i + 1,
                    child: Padding(padding: const EdgeInsets.only(bottom: 18), child: children[i]),
                  ),
              ],
            ),
          ),
        ),
    );
  }
}

/// Responsive grid of equal-width cells without fixed heights.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({super.key, required this.children, this.gap = 14, this.minCell = 300});
  final List<Widget> children;
  final double gap, minCell;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = (box.maxWidth / minCell).floor().clamp(1, 3);
      final cell = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final ch in children) SizedBox(width: cell, child: ch)],
      );
    });
  }
}
