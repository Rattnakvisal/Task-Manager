import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/workmind_theme.dart';
import 'motion.dart';

enum SweetAlertType { success, confirm, danger, warning, info, error }

/// Color and surface tokens shared across all Work-Mind modal cards and alerts.
class WorkMindModalPalette {
  const WorkMindModalPalette({
    required this.primary,
    required this.secondary,
    required this.softBg,
  });

  final Color primary;
  final Color secondary;
  final Color softBg;

  static const brand = WorkMindModalPalette(
    primary: Color(0xFF5B4DFF),
    secondary: Color(0xFF4338CA),
    softBg: Color(0xFFEEF2FF),
  );

  static const info = WorkMindModalPalette(
    primary: Color(0xFF0EA5E9),
    secondary: Color(0xFF2563EB),
    softBg: Color(0xFFF0F9FF),
  );

  static const success = WorkMindModalPalette(
    primary: Color(0xFF10B981),
    secondary: Color(0xFF059669),
    softBg: Color(0xFFECFDF5),
  );

  static const warning = WorkMindModalPalette(
    primary: Color(0xFFF59E0B),
    secondary: Color(0xFFD97706),
    softBg: Color(0xFFFFFBEB),
  );

  static const danger = WorkMindModalPalette(
    primary: Color(0xFFEF4444),
    secondary: Color(0xFFDC2626),
    softBg: Color(0xFFFEF2F2),
  );

  static const rose = WorkMindModalPalette(
    primary: Color(0xFFE11D48),
    secondary: Color(0xFFBE123C),
    softBg: Color(0xFFFFF1F2),
  );
}

/// Shared blurred-backdrop + spring-scale entrance transition matching About Work-Mind.
Widget buildWorkMindDialogTransition(
  BuildContext context,
  Animation<double> anim1,
  Animation<double> anim2,
  Widget child,
) {
  final fade = CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic);
  final scale = Tween<double>(
    begin: 0.88,
    end: 1.0,
  ).animate(CurvedAnimation(parent: anim1, curve: Curves.easeOutBack));
  final slide = Tween<Offset>(
    begin: const Offset(0, 0.04),
    end: Offset.zero,
  ).animate(fade);

  return FadeTransition(
    opacity: fade,
    child: Stack(
      children: [
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: ColoredBox(
              color: context.wm.modalBackdrop,
            ),
          ),
        ),
        Center(
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(scale: scale, child: child),
          ),
        ),
      ],
    ),
  );
}

/// Presents a Work-Mind styled modal card using the same visual language as About Work-Mind.
Future<T?> showWorkMindModalCard<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String barrierLabel = 'Work-Mind dialog',
}) {
  final disableMotion = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: Colors.transparent,
    transitionDuration: disableMotion
        ? Duration.zero
        : const Duration(milliseconds: 300),
    pageBuilder: (ctx, anim1, anim2) => builder(ctx),
    transitionBuilder: buildWorkMindDialogTransition,
  );
}

/// Presents a confirmation card matching About Work-Mind (always shown, including in tests).
Future<bool> showWorkMindConfirmDialog(
  BuildContext context, {
  required String badgeLabel,
  required String title,
  required String message,
  required IconData icon,
  WorkMindModalPalette palette = WorkMindModalPalette.danger,
  String confirmText = 'Confirm',
  String cancelText = 'Cancel',
}) async {
  final confirmed = await showWorkMindModalCard<bool>(
    context,
    barrierLabel: title,
    builder: (ctx) => WorkMindModalCard(
      badgeLabel: badgeLabel,
      title: title,
      subtitle: message,
      icon: icon,
      palette: palette,
      maxWidth: 360,
      footer: Row(
        children: [
          Expanded(
            child: WorkMindSecondaryButton(
              label: cancelText,
              onTap: () => Navigator.of(ctx).pop(false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: WorkMindGradientButton(
              label: confirmText,
              palette: palette,
              onTap: () => Navigator.of(ctx).pop(true),
            ),
          ),
        ],
      ),
    ),
  );
  return confirmed ?? false;
}

/// Unified Work-Mind modal card shell modeled directly after the About Work-Mind dialog.
class WorkMindModalCard extends StatefulWidget {
  const WorkMindModalCard({
    super.key,
    required this.badgeLabel,
    required this.title,
    this.subtitle,
    this.icon = CupertinoIcons.sparkles,
    this.palette = WorkMindModalPalette.brand,
    this.showSparkles = false,
    this.customOrb,
    this.body,
    this.footer,
    this.progressBar,
    this.maxWidth = 380,
    this.scrollableBody = true,
    this.bodyPadding = const EdgeInsets.fromLTRB(22, 4, 22, 16),
    this.footerPadding = const EdgeInsets.fromLTRB(22, 2, 22, 22),
  });

  final String badgeLabel;
  final String title;
  final String? subtitle;
  final IconData icon;
  final WorkMindModalPalette palette;
  final bool showSparkles;
  final Widget? customOrb;
  final Widget? body;
  final Widget? footer;
  final Widget? progressBar;
  final double maxWidth;
  final bool scrollableBody;
  final EdgeInsetsGeometry bodyPadding;
  final EdgeInsetsGeometry footerPadding;

  @override
  State<WorkMindModalCard> createState() => _WorkMindModalCardState();
}

class _WorkMindModalCardState extends State<WorkMindModalCard>
    with TickerProviderStateMixin {
  late final AnimationController _iconController;
  late final AnimationController _pulseController;
  bool _startedAnimations = false;

  @override
  void initState() {
    super.initState();
    _iconController = AnimationController(
      vsync: this,
      duration: isRunningInTest
          ? Duration.zero
          : const Duration(milliseconds: 520),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedAnimations) return;
    _startedAnimations = true;
    final disableMotion =
        isRunningInTest || MediaQuery.disableAnimationsOf(context);
    if (disableMotion) {
      _iconController.value = 1.0;
    } else {
      _iconController.forward();
      _pulseController.repeat();
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final palette = widget.palette;
    final iconScale = CurvedAnimation(
      parent: _iconController,
      curve: Curves.easeOutBack,
    );
    final iconPop = Tween<double>(begin: 0.45, end: 1.0).animate(iconScale);
    final headerTopBg = wm.isDark
        ? Color.alphaBlend(
            palette.primary.withValues(alpha: 0.16),
            wm.bgElevated,
          )
        : palette.softBg.withValues(alpha: 0.92);
    final orbSoftBg = wm.isDark
        ? Color.alphaBlend(
            palette.primary.withValues(alpha: 0.22),
            wm.bgSubtle,
          )
        : palette.softBg;
    final badgeTextColor = wm.isDark
        ? Color.lerp(palette.primary, Colors.white, 0.35)!
        : palette.secondary;

    final compactHeader = widget.body != null;
    final header = Container(
      width: double.infinity,
      padding: compactHeader
          ? const EdgeInsets.fromLTRB(22, 18, 22, 12)
          : const EdgeInsets.fromLTRB(24, 24, 24, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            headerTopBg,
            wm.bgElevated,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          widget.customOrb ??
              WorkMindStatusOrb(
                pulseController: _pulseController,
                popAnimation: iconPop,
                primaryColor: palette.primary,
                secondaryColor: palette.secondary,
                softBg: orbSoftBg,
                icon: widget.icon,
                showSparkles: widget.showSparkles,
                scale: compactHeader ? 0.84 : 1.0,
              ),
          SizedBox(height: compactHeader ? 10 : 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: wm.isDark ? 0.22 : 0.10),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              widget.badgeLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: badgeTextColor,
              ),
            ),
          ),
          SizedBox(height: compactHeader ? 8 : 10),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compactHeader ? 19.5 : 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.45,
              color: wm.textPrimary,
              height: 1.2,
            ),
          ),
          if (widget.subtitle != null && widget.subtitle!.trim().isNotEmpty) ...[
            SizedBox(height: compactHeader ? 6 : 8),
            Text(
              widget.subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compactHeader ? 13.5 : 14.5,
                color: wm.textMuted,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );

    final footer = widget.footer == null
        ? null
        : Padding(padding: widget.footerPadding, child: widget.footer);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: wm.bgElevated,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: wm.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: wm.isDark ? 0.48 : 0.16),
                blurRadius: 36,
                offset: const Offset(0, 18),
              ),
              BoxShadow(
                color: palette.primary.withValues(alpha: wm.isDark ? 0.16 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: widget.scrollableBody
              ? SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      header,
                      if (widget.body != null)
                        Padding(
                          padding: widget.bodyPadding,
                          child: widget.body,
                        ),
                      ?footer,
                      ?widget.progressBar,
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    header,
                    if (widget.body != null)
                      Flexible(
                        child: Padding(
                          padding: widget.bodyPadding,
                          child: widget.body,
                        ),
                      ),
                    ?footer,
                    ?widget.progressBar,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Primary Work-Mind gradient CTA button with tactile bounce.
class WorkMindGradientButton extends StatelessWidget {
  const WorkMindGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.palette = WorkMindModalPalette.brand,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final WorkMindModalPalette palette;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null || busy;
    return Opacity(
      opacity: disabled ? 0.65 : 1.0,
      child: BouncingInteractive(
        onTap: disabled ? null : onTap,
        child: Container(
          width: double.infinity,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.primary, palette.secondary],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else if (icon != null) ...[
                  Icon(icon, size: 17, color: Colors.white),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary neutral Work-Mind button with tactile bounce.
class WorkMindSecondaryButton extends StatelessWidget {
  const WorkMindSecondaryButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Opacity(
      opacity: onTap == null ? 0.6 : 1.0,
      child: BouncingInteractive(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: wm.bgMuted,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: wm.border),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: wm.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SweetAlert extends StatefulWidget {
  const SweetAlert({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.confirmText = 'OK',
    this.cancelText = 'Cancel',
    this.confirmColor,
    this.icon,
    this.autoCloseDuration,
    this.showTimerProgress = false,
  });

  final SweetAlertType type;
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final Color? confirmColor;
  final IconData? icon;
  final Duration? autoCloseDuration;
  final bool showTimerProgress;

  static Future<void> success(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'OK',
    Duration? autoCloseDuration = const Duration(milliseconds: 2200),
    bool showTimerProgress = true,
  }) async {
    if (isRunningInTest) return;
    await showWorkMindModalCard<void>(
      context,
      barrierLabel: 'SweetAlert',
      builder: (ctx) => SweetAlert(
        type: SweetAlertType.success,
        title: title,
        message: message,
        confirmText: confirmText,
        autoCloseDuration: autoCloseDuration,
        showTimerProgress: showTimerProgress,
      ),
    );
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Yes, Confirm',
    String cancelText = 'Cancel',
    Color? confirmColor,
    IconData? icon,
    bool isDanger = false,
  }) async {
    if (isRunningInTest) return true;
    final res = await showWorkMindModalCard<bool>(
      context,
      barrierLabel: 'SweetAlert',
      builder: (ctx) => SweetAlert(
        type: isDanger ? SweetAlertType.danger : SweetAlertType.confirm,
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        confirmColor: confirmColor,
        icon: icon,
      ),
    );
    return res ?? false;
  }

  static Future<bool> danger(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Yes, Delete',
    String cancelText = 'Cancel',
  }) => confirm(
    context,
    title: title,
    message: message,
    confirmText: confirmText,
    cancelText: cancelText,
    isDanger: true,
  );

  static Future<bool> warning(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Continue',
    String cancelText = 'Cancel',
  }) async {
    if (isRunningInTest) return true;
    final res = await showWorkMindModalCard<bool>(
      context,
      barrierLabel: 'SweetAlert',
      builder: (ctx) => SweetAlert(
        type: SweetAlertType.warning,
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
      ),
    );
    return res ?? false;
  }

  static Future<void> info(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Got It',
    Duration? autoCloseDuration,
    bool showTimerProgress = false,
  }) async {
    if (isRunningInTest) return;
    await showWorkMindModalCard<void>(
      context,
      barrierLabel: 'SweetAlert',
      builder: (ctx) => SweetAlert(
        type: SweetAlertType.info,
        title: title,
        message: message,
        confirmText: confirmText,
        autoCloseDuration: autoCloseDuration,
        showTimerProgress: showTimerProgress,
      ),
    );
  }

  static Future<void> error(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'OK',
    Duration? autoCloseDuration,
    bool showTimerProgress = false,
  }) async {
    if (isRunningInTest) return;
    await showWorkMindModalCard<void>(
      context,
      barrierLabel: 'SweetAlert',
      builder: (ctx) => SweetAlert(
        type: SweetAlertType.error,
        title: title,
        message: message,
        confirmText: confirmText,
        autoCloseDuration: autoCloseDuration,
        showTimerProgress: showTimerProgress,
      ),
    );
  }

  @override
  State<SweetAlert> createState() => _SweetAlertState();
}

class _SweetAlertState extends State<SweetAlert> with TickerProviderStateMixin {
  late final AnimationController _progressController;
  Timer? _autoCloseTimer;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: widget.autoCloseDuration ?? const Duration(milliseconds: 2200),
    );

    if (!isRunningInTest && widget.autoCloseDuration != null) {
      if (widget.showTimerProgress) {
        _progressController.forward(from: 0);
      }
      _autoCloseTimer = Timer(widget.autoCloseDuration!, () {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  WorkMindModalPalette get _palette => switch (widget.type) {
    SweetAlertType.success => WorkMindModalPalette.success,
    SweetAlertType.confirm => WorkMindModalPalette(
      primary: widget.confirmColor ?? const Color(0xFF5B4DFF),
      secondary: const Color(0xFF4338CA),
      softBg: const Color(0xFFEEF2FF),
    ),
    SweetAlertType.danger => WorkMindModalPalette(
      primary: widget.confirmColor ?? const Color(0xFFEF4444),
      secondary: const Color(0xFFDC2626),
      softBg: const Color(0xFFFEF2F2),
    ),
    SweetAlertType.warning => WorkMindModalPalette(
      primary: widget.confirmColor ?? const Color(0xFFF59E0B),
      secondary: const Color(0xFFD97706),
      softBg: const Color(0xFFFFFBEB),
    ),
    SweetAlertType.info => WorkMindModalPalette.info,
    SweetAlertType.error => WorkMindModalPalette.rose,
  };

  IconData get _iconData =>
      widget.icon ??
      switch (widget.type) {
        SweetAlertType.success => CupertinoIcons.checkmark_alt,
        SweetAlertType.confirm => CupertinoIcons.question_circle_fill,
        SweetAlertType.danger => CupertinoIcons.trash_fill,
        SweetAlertType.warning => CupertinoIcons.exclamationmark_triangle_fill,
        SweetAlertType.info => CupertinoIcons.info_circle_fill,
        SweetAlertType.error => CupertinoIcons.xmark_circle_fill,
      };

  String get _badgeLabel => switch (widget.type) {
    SweetAlertType.success => 'SUCCESS',
    SweetAlertType.confirm => 'CONFIRM ACTION',
    SweetAlertType.danger => 'PLEASE CONFIRM',
    SweetAlertType.warning => 'HEADS UP',
    SweetAlertType.info => 'INFORMATION',
    SweetAlertType.error => 'SOMETHING WENT WRONG',
  };

  bool get _isTwoButton =>
      widget.type == SweetAlertType.confirm ||
      widget.type == SweetAlertType.danger ||
      widget.type == SweetAlertType.warning;

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return WorkMindModalCard(
      badgeLabel: _badgeLabel,
      title: widget.title,
      subtitle: widget.message,
      icon: _iconData,
      palette: palette,
      showSparkles: widget.type == SweetAlertType.success,
      maxWidth: 360,
      footerPadding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
      footer: _isTwoButton
          ? Row(
              children: [
                Expanded(
                  child: WorkMindSecondaryButton(
                    label: widget.cancelText,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: WorkMindGradientButton(
                    label: widget.confirmText,
                    palette: palette,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            )
          : WorkMindGradientButton(
              label: widget.confirmText,
              palette: palette,
              onTap: () => Navigator.of(context).pop(true),
            ),
      progressBar:
          widget.autoCloseDuration != null && widget.showTimerProgress
              ? AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, _) {
                    final remaining = (1.0 - _progressController.value).clamp(
                      0.0,
                      1.0,
                    );
                    return Container(
                      height: 4,
                      width: double.infinity,
                      color: context.wm.bgMuted,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: remaining,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [palette.primary, palette.secondary],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                )
              : null,
    );
  }
}

/// Pulsing orb icon badge featured at the top of every Work-Mind modal card.
class WorkMindStatusOrb extends StatelessWidget {
  const WorkMindStatusOrb({
    super.key,
    required this.pulseController,
    required this.popAnimation,
    required this.primaryColor,
    required this.secondaryColor,
    required this.softBg,
    required this.icon,
    required this.showSparkles,
    this.scale = 1.0,
  });

  final AnimationController pulseController;
  final Animation<double> popAnimation;
  final Color primaryColor;
  final Color secondaryColor;
  final Color softBg;
  final IconData icon;
  final bool showSparkles;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 102 * scale,
      height: 102 * scale,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: pulseController,
            builder: (context, _) {
              final t = pulseController.value;
              final ringScale = 0.78 + (0.34 * t);
              final opacity = (1.0 - t) * 0.35;
              return Transform.scale(
                scale: ringScale,
                child: Container(
                  width: 88 * scale,
                  height: 88 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor.withValues(alpha: opacity),
                      width: 2.5,
                    ),
                  ),
                ),
              );
            },
          ),
          Container(
            width: 78 * scale,
            height: 78 * scale,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: softBg,
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.16),
                width: 1.5,
              ),
            ),
          ),
          ScaleTransition(
            scale: popAnimation,
            child: Container(
              width: 58 * scale,
              height: 58 * scale,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primaryColor, secondaryColor],
                ),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.34),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(icon, size: 28 * scale, color: Colors.white),
            ),
          ),
          if (showSparkles)
            Positioned.fill(
              child: CustomPaint(
                painter: _SparklesPainter(
                  animation: popAnimation,
                  color: primaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SparklesPainter extends CustomPainter {
  _SparklesPainter({required this.animation, required this.color})
    : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value.clamp(0.0, 1.0);
    if (t < 0.2) return;
    final alpha = ((t - 0.2) / 0.8).clamp(0.0, 1.0);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width * 0.41) * (0.7 + 0.3 * t);
    final paint = Paint()..style = PaintingStyle.fill;

    const angles = <double>[-0.85, -2.25, 0.55, 2.55, -0.15, 1.45];
    for (var i = 0; i < angles.length; i++) {
      final a = angles[i];
      final dist = radius + (i.isEven ? 3.5 : -2.0);
      final pos = Offset(
        center.dx + math.cos(a) * dist,
        center.dy + math.sin(a) * dist,
      );
      paint.color = (i.isEven ? color : const Color(0xFFF59E0B)).withValues(
        alpha: alpha * 0.85,
      );
      canvas.drawCircle(pos, i.isEven ? 2.8 : 2.1, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklesPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.animation != animation;
}
