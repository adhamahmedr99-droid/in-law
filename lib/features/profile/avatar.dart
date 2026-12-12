import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// A member's picture in a circle. Falls back to their initials on the theme's
/// gold when there is no picture, or when the stored one cannot be decoded.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.name, this.bytes, this.size = 48, this.borderColor});

  final String name;
  final Uint8List? bytes;
  final double size;
  final Color? borderColor;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    String first(String s) => s.isEmpty ? '' : s.substring(0, 1);
    if (parts.isEmpty) return '؟';
    if (parts.length == 1) return first(parts.first).toUpperCase();
    return (first(parts.first) + first(parts[1])).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: c.gold,
      child: Text(
        initialsOf(name),
        style: TextStyle(color: c.onGold, fontWeight: FontWeight.w600, fontSize: size * 0.36),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.surfaceAlt,
        border: Border.all(color: borderColor ?? c.border, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes == null
          ? fallback
          : Image.memory(
              bytes!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}
