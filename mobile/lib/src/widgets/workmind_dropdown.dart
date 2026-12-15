import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/workmind_theme.dart';

/// Option descriptor for WorkMind's anchored dropdown menus and action popovers.
class WorkMindDropdownOption<T> {
  const WorkMindDropdownOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.dotColor,
    this.accentColor,
    this.bgColor,
    this.trailingText,
    this.triggerLabel,
    this.isDestructive = false,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? dotColor;
  final Color? accentColor;
  final Color? bgColor;
  final String? trailingText;
  final String? triggerLabel;
  final bool isDestructive;
}

/// Sleek pill-shaped dropdown trigger that opens an anchored floating menu directly on tap.
class WorkMindDropdownButton<T> extends StatefulWidget {
  const WorkMindDropdownButton({
    super.key,
    required this.value,
    required this.options,
    required this.onSelected,
    required this.sheetTitle,
    this.sheetBadge = 'SELECT OPTION',
    this.sheetSubtitle,
    this.sheetIcon = CupertinoIcons.slider_horizontal_3,
    this.tooltip,
    this.prefixLabel,
    this.placeholder = 'Select',
    this.active = false,
    this.leadingIcon,
    this.leadingDotColor,
    this.accentColor,
    this.compact = false,
    this.expanded = false,
  });

  final T value;
  final List<WorkMindDropdownOption<T>> options;
  final ValueChanged<T> onSelected;
  final String sheetTitle;
  final String sheetBadge;
  final String? sheetSubtitle;
  final IconData sheetIcon;
  final String? tooltip;
  final String? prefixLabel;
  final String placeholder;
  final bool active;
  final IconData? leadingIcon;
  final Color? leadingDotColor;
  final Color? accentColor;
  final bool compact;
  final bool expanded;

  @override
  State<WorkMindDropdownButton<T>> createState() =>
      _WorkMindDropdownButtonState<T>();
}

class _WorkMindDropdownButtonState<T> extends State<WorkMindDropdownButton<T>> {
  bool _isOpen = false;

  WorkMindDropdownOption<T>? get _selectedOption {
    for (final option in widget.options) {
      if (option.value == widget.value) return option;
    }
    return null;
  }

  Future<void> _openDropdown(BuildContext anchorContext) async {
    if (_isOpen) return;
    HapticFeedback.selectionClick();
    setState(() => _isOpen = true);
    try {
      final chosen = await showWorkMindDropdownSheet<T>(
        anchorContext,
        anchorContext: anchorContext,
        badgeLabel: widget.sheetBadge,
        title: widget.sheetTitle,
        subtitle: widget.sheetSubtitle,
        icon: widget.sheetIcon,
        selectedValue: widget.value,
        options: widget.options,
      );
      if (chosen != null && mounted) {
        widget.onSelected(chosen);
      }
    } finally {
      if (mounted) {
        setState(() => _isOpen = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final selected = _selectedOption;
    final highlighted = widget.active || _isOpen;
    final tint =
        widget.accentColor ?? selected?.accentColor ?? wm.brandForeground;
    final dotColor = widget.leadingDotColor ?? selected?.dotColor;
    final icon = widget.leadingIcon ?? selected?.icon;
    final displayText =
        selected?.triggerLabel ?? selected?.label ?? widget.placeholder;

    final pillBg = highlighted
        ? (selected?.bgColor ?? wm.brandSoftBg)
        : wm.bgElevated;
    final pillBorder = highlighted
        ? tint.withValues(alpha: wm.isDark ? 0.6 : 0.45)
        : wm.border;
    final textColor = highlighted ? tint : wm.textPrimary;

    final labelWidget = Text.rich(
      TextSpan(
        children: [
          if (widget.prefixLabel != null)
            TextSpan(
              text: '${widget.prefixLabel} ',
              style: TextStyle(
                fontSize: widget.compact ? 11.5 : 12,
                fontWeight: FontWeight.w600,
                color: wm.textMuted,
              ),
            ),
          TextSpan(
            text: displayText,
            style: TextStyle(
              fontSize: widget.compact ? 12 : 12.5,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: -0.15,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final button = Builder(
      builder: (anchorContext) => Material(
        color: pillBg,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: () => _openDropdown(anchorContext),
          borderRadius: BorderRadius.circular(13),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 10.5 : 12,
              vertical: widget.compact ? 7.5 : 9,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: pillBorder,
                width: highlighted ? 1.3 : 1.0,
              ),
              boxShadow: highlighted
                  ? [
                      BoxShadow(
                        color: tint.withValues(alpha: wm.isDark ? 0.2 : 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : wm.softShadow,
            ),
            child: Row(
              mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: dotColor.withValues(alpha: 0.35),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                ] else if (icon != null) ...[
                  Icon(
                    icon,
                    size: widget.compact ? 13.5 : 15,
                    color: highlighted ? tint : wm.textMuted,
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.expanded)
                  Expanded(child: labelWidget)
                else
                  Flexible(child: labelWidget),
                const SizedBox(width: 5),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    CupertinoIcons.chevron_down,
                    size: widget.compact ? 11.5 : 12.5,
                    color: highlighted ? tint : wm.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// Anchored floating dropdown menu container widget rendered inside [_WorkMindDropdownRoute].
class WorkMindDropdownMenu<T> extends StatelessWidget {
  const WorkMindDropdownMenu({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelect,
  });

  final List<WorkMindDropdownOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          color: wm.bgElevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: wm.isDark ? wm.borderStrong : wm.border,
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: wm.isDark ? 0.48 : 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
              spreadRadius: -4,
            ),
            BoxShadow(
              color: wm.brand.withValues(alpha: wm.isDark ? 0.12 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < options.length; i++) ...[
                  _WorkMindDropdownMenuItem<T>(
                    option: options[i],
                    selected: options[i].value == selectedValue,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelect(options[i].value);
                    },
                  ),
                  if (i < options.length - 1) const SizedBox(height: 2),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a crisp anchored dropdown menu directly beneath (or above) [anchorContext].
Future<T?> showWorkMindDropdownSheet<T>(
  BuildContext context, {
  BuildContext? anchorContext,
  String badgeLabel = 'SELECT',
  required String title,
  String? subtitle,
  IconData icon = CupertinoIcons.slider_horizontal_3,
  required T? selectedValue,
  required List<WorkMindDropdownOption<T>> options,
  String cancelLabel = 'Close',
}) {
  final targetContext = anchorContext ?? context;
  final navigator = Navigator.of(targetContext);
  final overlayBox =
      Overlay.of(targetContext).context.findRenderObject() as RenderBox?;
  final triggerBox = targetContext.findRenderObject() as RenderBox?;

  Rect? anchorRect;
  if (triggerBox != null &&
      triggerBox.attached &&
      triggerBox.hasSize &&
      overlayBox != null &&
      overlayBox.attached &&
      overlayBox.hasSize) {
    final topLeft = triggerBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    anchorRect = topLeft & triggerBox.size;
  }

  final hasSubtitles = options.any(
    (option) => option.subtitle != null && option.subtitle!.trim().isNotEmpty,
  );
  final minMenuWidth = hasSubtitles ? 248.0 : 204.0;
  final maxMenuWidth = hasSubtitles ? 300.0 : 264.0;

  return navigator.push<T>(
    _WorkMindDropdownRoute<T>(
      anchorRect: anchorRect,
      minWidth: minMenuWidth,
      maxWidth: maxMenuWidth,
      barrierLabelText: title,
      barrierTint: Colors.black.withValues(
        alpha: targetContext.wm.isDark ? 0.22 : 0.06,
      ),
      options: options,
      selectedValue: selectedValue,
    ),
  );
}

class _WorkMindDropdownRoute<T> extends PopupRoute<T> {
  _WorkMindDropdownRoute({
    required this.anchorRect,
    required this.minWidth,
    required this.maxWidth,
    required this.barrierLabelText,
    required this.barrierTint,
    required this.options,
    required this.selectedValue,
  });

  final Rect? anchorRect;
  final double minWidth;
  final double maxWidth;
  final String barrierLabelText;
  final Color barrierTint;
  final List<WorkMindDropdownOption<T>> options;
  final T? selectedValue;

  @override
  Color get barrierColor => barrierTint;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => barrierLabelText;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 175);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 130);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final viewPadding = media.padding;
    final fallbackAnchor = Rect.fromCenter(
      center: Offset(screenSize.width / 2, screenSize.height * 0.28),
      width: minWidth,
      height: 0,
    );
    final resolvedAnchor = anchorRect ?? fallbackAnchor;
    final alignRight = resolvedAnchor.center.dx > screenSize.width * 0.55;
    final belowSpace =
        screenSize.height - viewPadding.bottom - 12.0 - (resolvedAnchor.bottom + 6.0);
    final aboveSpace =
        (resolvedAnchor.top - 6.0) - (viewPadding.top + 8.0);
    final opensBelow = belowSpace >= 180.0 || belowSpace >= aboveSpace;

    final scaleOrigin = Alignment(
      alignRight ? 0.92 : -0.92,
      opensBelow ? -1.0 : 1.0,
    );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return CustomSingleChildLayout(
      delegate: _WorkMindDropdownLayoutDelegate(
        anchorRect: resolvedAnchor,
        viewPadding: viewPadding,
        minWidth: minWidth,
        maxWidth: maxWidth,
        alignRight: alignRight,
      ),
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved),
          alignment: scaleOrigin,
          child: WorkMindDropdownMenu<T>(
            options: options,
            selectedValue: selectedValue,
            onSelect: (value) => Navigator.of(context).pop(value),
          ),
        ),
      ),
    );
  }
}

class _WorkMindDropdownLayoutDelegate extends SingleChildLayoutDelegate {
  _WorkMindDropdownLayoutDelegate({
    required this.anchorRect,
    required this.viewPadding,
    required this.minWidth,
    required this.maxWidth,
    required this.alignRight,
  });

  final Rect anchorRect;
  final EdgeInsets viewPadding;
  final double minWidth;
  final double maxWidth;
  final bool alignRight;

  static const double _horizontalMargin = 12.0;
  static const double _verticalGap = 6.0;

  double _spaceBelow(Size size) => math.max(
    0.0,
    size.height - viewPadding.bottom - _horizontalMargin - (anchorRect.bottom + _verticalGap),
  );

  double _spaceAbove() => math.max(
    0.0,
    (anchorRect.top - _verticalGap) - (viewPadding.top + 8.0),
  );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final screen = constraints.biggest;
    final availableWidth = math.max(160.0, screen.width - _horizontalMargin * 2);
    final desiredWidth = math
        .max(anchorRect.width, minWidth)
        .clamp(
          math.min(minWidth, availableWidth),
          math.min(maxWidth, availableWidth),
        )
        .toDouble();
    final maxH = math
        .max(_spaceBelow(screen), _spaceAbove())
        .clamp(
          120.0,
          math.max(
            120.0,
            screen.height - viewPadding.top - viewPadding.bottom - 24.0,
          ),
        )
        .toDouble();

    return BoxConstraints(
      minWidth: desiredWidth,
      maxWidth: desiredWidth,
      minHeight: 0,
      maxHeight: maxH,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxDx = math.max(
      _horizontalMargin,
      size.width - childSize.width - _horizontalMargin,
    );
    final preferredDx = alignRight
        ? anchorRect.right - childSize.width
        : anchorRect.left;
    final dx = preferredDx.clamp(_horizontalMargin, maxDx);

    final topMin = viewPadding.top + 8.0;
    final bottomMax = size.height - viewPadding.bottom - _horizontalMargin;
    final spaceBelow = _spaceBelow(size);
    final spaceAbove = _spaceAbove();

    final double dy;
    if (childSize.height <= spaceBelow || spaceBelow >= spaceAbove) {
      dy = (anchorRect.bottom + _verticalGap).clamp(
        topMin,
        math.max(topMin, bottomMax - childSize.height),
      );
    } else {
      dy = math.max(
        topMin,
        anchorRect.top - _verticalGap - childSize.height,
      );
    }

    return Offset(dx, dy);
  }

  @override
  bool shouldRelayout(_WorkMindDropdownLayoutDelegate oldDelegate) {
    return anchorRect != oldDelegate.anchorRect ||
        viewPadding != oldDelegate.viewPadding ||
        minWidth != oldDelegate.minWidth ||
        maxWidth != oldDelegate.maxWidth ||
        alignRight != oldDelegate.alignRight;
  }
}

class _WorkMindDropdownMenuItem<T> extends StatelessWidget {
  const _WorkMindDropdownMenuItem({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final WorkMindDropdownOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final tint = option.isDestructive
        ? wm.dangerFg
        : (option.accentColor ?? wm.brandForeground);
    final selectedBg = option.bgColor ?? wm.brandSoftBg;
    final itemBg = selected
        ? selectedBg
        : (option.isDestructive
              ? wm.dangerBg.withValues(alpha: wm.isDark ? 0.35 : 0.45)
              : Colors.transparent);

    return Material(
      color: itemBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(
                    color: tint.withValues(alpha: wm.isDark ? 0.55 : 0.36),
                    width: 1.0,
                  )
                : null,
          ),
          child: Row(
            children: [
              if (option.icon != null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: wm.isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(8.5),
                  ),
                  child: Icon(option.icon, size: 15, color: tint),
                )
              else if (option.dotColor != null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: option.dotColor!.withValues(
                      alpha: wm.isDark ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(8.5),
                  ),
                  child: Center(
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: option.dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              if (option.icon != null || option.dotColor != null)
                const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: option.isDestructive
                            ? wm.dangerFg
                            : (selected ? tint : wm.textPrimary),
                      ),
                    ),
                    if (option.subtitle != null &&
                        option.subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        option.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: wm.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
              if (option.trailingText != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: wm.bgSubtle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: wm.border),
                  ),
                  child: Text(
                    option.trailingText!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: wm.textMuted,
                    ),
                  ),
                ),
              ],
              if (selected) ...[
                const SizedBox(width: 6),
                Icon(
                  CupertinoIcons.checkmark_alt,
                  size: 16,
                  color: tint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
