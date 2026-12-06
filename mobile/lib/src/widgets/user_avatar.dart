import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/workmind_theme.dart';

/// Shared circular user avatar supporting synced Data URI images, HTTPS URLs,
/// monogram fallback, and an optional interactive camera overlay badge.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 54,
    this.fontSize,
    this.borderColor,
    this.borderWidth = 2,
    this.gradientColors,
    this.backgroundColor,
    this.foregroundColor,
    this.showShadow = false,
    this.showCameraBadge = false,
    this.showVerifiedBadge = false,
    this.onTap,
  });

  final String? name;
  final String? avatarUrl;
  final double size;
  final double? fontSize;
  final Color? borderColor;
  final double borderWidth;
  final List<Color>? gradientColors;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool showShadow;
  final bool showCameraBadge;
  final bool showVerifiedBadge;
  final VoidCallback? onTap;

  static String initialsFor(String? raw) {
    final parts = (raw ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  static final LinkedHashMap<String, Uint8List> _dataUriCache =
      LinkedHashMap<String, Uint8List>();

  static Uint8List? decodeDataUri(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (!trimmed.startsWith('data:image/')) return null;
    final cached = _dataUriCache[trimmed];
    if (cached != null) return cached;

    final commaIndex = trimmed.indexOf(',');
    if (commaIndex < 0 || commaIndex >= trimmed.length - 1) return null;
    try {
      final bytes = base64Decode(
        trimmed.substring(commaIndex + 1).replaceAll(RegExp(r'\s+'), ''),
      );
      if (bytes.isEmpty) return null;
      if (_dataUriCache.length >= 16) {
        _dataUriCache.remove(_dataUriCache.keys.first);
      }
      _dataUriCache[trimmed] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final initials = initialsFor(name);
    final decodedBytes = decodeDataUri(avatarUrl);
    final isNetworkUrl =
        decodedBytes == null &&
        avatarUrl != null &&
        (avatarUrl!.startsWith('https://') || avatarUrl!.startsWith('http://'));
    final resolvedBorderColor =
        borderColor ?? (wm.isDark ? wm.borderStrong : Colors.white);
    final resolvedFg = foregroundColor ?? Colors.white;
    final resolvedFontSize = fontSize ?? (size * 0.36);

    Widget fallback() => Center(
      child: Text(
        initials,
        style: TextStyle(
          color: resolvedFg,
          fontSize: resolvedFontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );

    Widget inner;
    if (decodedBytes != null) {
      inner = Image.memory(
        decodedBytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback(),
      );
    } else if (isNetworkUrl) {
      inner = Image.network(
        avatarUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    } else {
      inner = fallback();
    }

    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gradientColors == null ? (backgroundColor ?? wm.brand) : null,
        gradient: gradientColors != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors!,
              )
            : backgroundColor == null
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5B4DFF), Color(0xFF7C3AED)],
              )
            : null,
        border: borderWidth > 0
            ? Border.all(color: resolvedBorderColor, width: borderWidth)
            : null,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: wm.brand.withValues(alpha: wm.isDark ? 0.36 : 0.24),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: ClipOval(child: inner),
    );

    final badgeSize = (size * 0.34).clamp(20.0, 30.0);
    final widgetTree = Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        if (showCameraBadge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: wm.brand,
                shape: BoxShape.circle,
                border: Border.all(
                  color: wm.isDark ? wm.bgElevated : Colors.white,
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                CupertinoIcons.camera_fill,
                size: badgeSize * 0.52,
                color: Colors.white,
              ),
            ),
          )
        else if (showVerifiedBadge)
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: badgeSize * 0.88,
              height: badgeSize * 0.88,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(
                  color: wm.isDark ? wm.bgElevated : Colors.white,
                  width: 2,
                ),
              ),
              child: Icon(
                CupertinoIcons.checkmark_alt,
                size: badgeSize * 0.48,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );

    if (onTap == null) return widgetTree;
    return Semantics(
      button: true,
      label: 'Change profile photo',
      child: GestureDetector(
        onTap: onTap,
        child: widgetTree,
      ),
    );
  }
}
