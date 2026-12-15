import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../utils/app_strings.dart';
import 'motion.dart';
import 'sweet_alert.dart';

/// Requests an OTP for an authenticated account change, then presents the
/// Work-Mind OTP verification modal and returns the short-lived token.
Future<String?> requestAndVerifyAccountOtp(
  BuildContext context, {
  required AppState state,
  required String purpose,
  String? newEmail,
  String? currentPassword,
  String? title,
  String? subtitle,
  VoidCallback? onBeforeDialog,
}) async {
  late String maskedEmail;
  var initialCooldown = 60;

  try {
    final sendData = await state.sendAccountOtp(
      purpose: purpose,
      newEmail: newEmail,
      currentPassword: currentPassword,
    );
    maskedEmail =
        (sendData['masked_email'] as String?) ??
        (newEmail ?? state.user?.email ?? 'your email');
    initialCooldown = (sendData['cooldown'] as num?)?.toInt() ?? 60;
  } on ApiException catch (error) {
    if (error.statusCode == 429 && error.retryAfter != null) {
      maskedEmail = newEmail ?? state.user?.email ?? 'your email';
      initialCooldown = error.retryAfter!;
    } else {
      rethrow;
    }
  }

  onBeforeDialog?.call();
  if (!context.mounted) return null;
  return showOtpVerificationDialog(
    context,
    state: state,
    maskedEmail: maskedEmail,
    initialCooldown: initialCooldown,
    title: title,
    subtitle: subtitle,
    onResend: () => state.sendAccountOtp(
      purpose: purpose,
      newEmail: newEmail,
      currentPassword: currentPassword,
    ),
    onVerify: (otp) async {
      final res = await state.verifyAccountOtp(
        purpose: purpose,
        otp: otp,
        newEmail: newEmail,
      );
      final token = res['verification_token'] as String?;
      if (token == null || token.isEmpty) {
        throw const ApiException('Verification did not return a token.');
      }
      return token;
    },
  );
}

Future<String?> showOtpVerificationDialog(
  BuildContext context, {
  required AppState state,
  required String maskedEmail,
  int initialCooldown = 60,
  required Future<Map<String, dynamic>> Function() onResend,
  required Future<String> Function(String otp) onVerify,
  String? title,
  String? subtitle,
}) {
  return showWorkMindModalCard<String>(
    context,
    barrierDismissible: false,
    barrierLabel: wmText(state.isKhmer, 'Verify OTP', 'ផ្ទៀងផ្ទាត់ OTP'),
    builder: (ctx) => _OtpVerificationCard(
      state: state,
      maskedEmail: maskedEmail,
      initialCooldown: initialCooldown,
      onResend: onResend,
      onVerify: onVerify,
      title: title,
      subtitle: subtitle,
    ),
  );
}

class _OtpVerificationCard extends StatefulWidget {
  const _OtpVerificationCard({
    required this.state,
    required this.maskedEmail,
    required this.initialCooldown,
    required this.onResend,
    required this.onVerify,
    this.title,
    this.subtitle,
  });

  final AppState state;
  final String maskedEmail;
  final int initialCooldown;
  final Future<Map<String, dynamic>> Function() onResend;
  final Future<String> Function(String otp) onVerify;
  final String? title;
  final String? subtitle;

  @override
  State<_OtpVerificationCard> createState() => _OtpVerificationCardState();
}

class _OtpVerificationCardState extends State<_OtpVerificationCard> {
  final _otpController = TextEditingController();
  Timer? _timer;
  late int _cooldown = widget.initialCooldown;
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  bool get _isKm => widget.state.isKhmer;
  String _t(String en, String km) => wmText(_isKm, en, km);

  @override
  void initState() {
    super.initState();
    _startTimer(_cooldown);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds < 0 ? 0 : seconds);
    if (_cooldown <= 0 || isRunningInTest) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _submit() async {
    if (_verifying || _resending) return;
    final clean = _otpController.text.replaceAll(RegExp(r'\D+'), '');
    if (clean.length != 6) {
      setState(() {
        _error = _t(
          'Please enter the 6-digit verification code.',
          'សូមបញ្ចូលលេខកូដ OTP ៦ ខ្ទង់។',
        );
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final token = await widget.onVerify(clean);
      if (mounted) Navigator.of(context).pop(token);
    } on ApiException catch (err) {
      if (mounted) setState(() => _error = err.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not verify the code. Please try again.',
            'មិនអាចផ្ទៀងផ្ទាត់លេខកូដបានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_verifying || _resending || _cooldown > 0) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      final data = await widget.onResend();
      final nextCooldown = (data['cooldown'] as num?)?.toInt() ?? 60;
      _startTimer(nextCooldown);
    } on ApiException catch (err) {
      if (mounted) {
        setState(() => _error = err.message);
        if (err.retryAfter != null) {
          _startTimer(err.retryAfter!);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not resend code. Please try again.',
            'មិនអាចផ្ញើកូដម្តងទៀតបានទេ។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final busy = _verifying || _resending;
    return WorkMindModalCard(
      badgeLabel: _t('OTP VERIFICATION', 'ការផ្ទៀងផ្ទាត់ OTP'),
      title: widget.title ?? _t('Verify OTP Code', 'ផ្ទៀងផ្ទាត់កូដ OTP'),
      subtitle:
          widget.subtitle ??
          _t(
            'Enter the 6-digit code sent to ${widget.maskedEmail}',
            'បញ្ចូលកូដ ៦ ខ្ទង់ដែលបានផ្ញើទៅ ${widget.maskedEmail}',
          ),
      icon: CupertinoIcons.lock_shield_fill,
      palette: WorkMindModalPalette.brand,
      maxWidth: 380,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('otp-dialog-input'),
            controller: _otpController,
            enabled: !busy,
            autofocus: !isRunningInTest,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: wm.textPrimary,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '000000',
              hintStyle: TextStyle(
                color: wm.textFaint,
                letterSpacing: 8,
              ),
              filled: true,
              fillColor: wm.inputFill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: wm.inputBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: wm.inputBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: wm.brand, width: 1.7),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: wm.dangerBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: wm.dangerBorder),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  color: wm.dangerFg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  _t('Expires in 10 minutes', 'មានសុពលភាព ១០ នាទី'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: wm.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('otp-dialog-resend'),
                onPressed: (busy || _cooldown > 0) ? null : _resend,
                child: Text(
                  _cooldown > 0
                      ? _t(
                          'Resend (${_cooldown}s)',
                          'ផ្ញើម្តងទៀត (${_cooldown}s)',
                        )
                      : _t('Resend code', 'ផ្ញើកូដម្តងទៀត'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _cooldown > 0 ? wm.textFaint : wm.brandForeground,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      footer: Row(
        children: [
          Expanded(
            child: WorkMindSecondaryButton(
              label: _t('Cancel', 'បោះបង់'),
              onTap: busy ? null : () => Navigator.of(context).pop(null),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: WorkMindGradientButton(
              key: const ValueKey('otp-dialog-verify-btn'),
              label: _verifying
                  ? _t('Verifying…', 'កំពុងផ្ទៀងផ្ទាត់…')
                  : _t('Verify & Save', 'ផ្ទៀងផ្ទាត់ & រក្សាទុក'),
              palette: WorkMindModalPalette.brand,
              busy: _verifying,
              onTap: busy ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
