import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../widgets/motion.dart';
import '../../widgets/sweet_alert.dart';
import 'auth_screen.dart' show PasswordStrengthMeter;

enum _ForgotStep { email, verify, reset }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.state,
    this.initialEmail = '',
  });

  final AppState state;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  _ForgotStep _step = _ForgotStep.email;
  String _maskedEmail = '';
  String? _verificationToken;
  int _cooldown = 0;
  Timer? _timer;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  bool get _isKm => widget.state.isKhmer;
  String _t(String en, String km) => wmText(_isKm, en, km);

  @override
  void initState() {
    super.initState();
    _password.addListener(_onPasswordChanged);
    widget.state.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _onPasswordChanged() {
    if (_step == _ForgotStep.reset && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.state.removeListener(_onStateChanged);
    _password.removeListener(_onPasswordChanged);
    _email.dispose();
    _otp.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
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

  Future<void> _sendOtp() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final res = await widget.state.sendPasswordResetOtp(_email.text);
      if (!mounted) return;
      _maskedEmail = (res['masked_email'] as String?) ?? _email.text.trim();
      _startCooldown((res['cooldown'] as num?)?.toInt() ?? 60);
      setState(() {
        _step = _ForgotStep.verify;
        _otp.clear();
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      if (err.statusCode == 429 && err.retryAfter != null) {
        _maskedEmail = _email.text.trim();
        _startCooldown(err.retryAfter!);
        setState(() {
          _step = _ForgotStep.verify;
          _error = err.message;
        });
      } else {
        setState(() => _error = err.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not send verification code. Please try again.',
            'មិនអាចផ្ញើលេខកូដផ្ទៀងផ្ទាត់បានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final res = await widget.state.verifyPasswordResetOtp(
        email: _email.text,
        otp: _otp.text,
      );
      if (!mounted) return;
      final token = res['verification_token'] as String?;
      if (token == null || token.isEmpty) {
        throw const ApiException('Verification failed. Please request a new code.');
      }
      _timer?.cancel();
      setState(() {
        _verificationToken = token;
        _step = _ForgotStep.reset;
      });
    } on ApiException catch (err) {
      if (mounted) setState(() => _error = err.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not verify code. Please try again.',
            'មិនអាចផ្ទៀងផ្ទាត់លេខកូដបានទេ។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy || !_form.currentState!.validate()) return;
    final token = _verificationToken;
    if (token == null || token.isEmpty) {
      setState(() => _step = _ForgotStep.email);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.state.resetPasswordWithOtp(
        email: _email.text,
        verificationToken: token,
        password: _password.text,
        confirmation: _confirmation.text,
      );
      if (!mounted) return;
      await SweetAlert.success(
        context,
        title: _t('Password Reset!', 'បានប្តូរពាក្យសម្ងាត់ថ្មី!'),
        message: _t(
          'Your password has been updated. Please sign in with your new password.',
          'ពាក្យសម្ងាត់របស់អ្នកត្រូវបានកែប្រែជោគជ័យ។ សូមចូលគណនីដោយប្រើពាក្យសម្ងាត់ថ្មី។',
        ),
        confirmText: _t('Back to Sign In', 'ត្រឡប់ទៅចូលគណនី'),
      );
      if (mounted) Navigator.of(context).pop(_email.text.trim());
    } on ApiException catch (err) {
      if (mounted) setState(() => _error = err.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not reset password. Please try again.',
            'មិនអាចប្តូរពាក្យសម្ងាត់បានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Scaffold(
      backgroundColor: wm.bgPrimary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          key: const ValueKey('forgot-password-back'),
                          onTap: _busy ? null : () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: wm.bgElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: wm.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back_rounded,
                                  size: 15,
                                  color: wm.textPrimary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _t('Sign in', 'ចូលគណនី'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: wm.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: _busy ? null : widget.state.toggleLanguage,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: wm.bgElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: wm.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.globe,
                                  size: 13.5,
                                  color: wm.brandForeground,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isKm ? 'ខ្មែរ' : 'EN',
                                  style: TextStyle(
                                    color: wm.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _t('ACCOUNT RECOVERY', 'ស្តារគណនីឡើងវិញ'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: wm.brandForeground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      switch (_step) {
                        _ForgotStep.email => _t(
                          'Forgot password?',
                          'ភ្លេចពាក្យសម្ងាត់?',
                        ),
                        _ForgotStep.verify => _t(
                          'Verify OTP code',
                          'ផ្ទៀងផ្ទាត់លេខកូដ OTP',
                        ),
                        _ForgotStep.reset => _t(
                          'Set new password',
                          'កំណត់ពាក្យសម្ងាត់ថ្មី',
                        ),
                      },
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: wm.textPrimary,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      switch (_step) {
                        _ForgotStep.email => _t(
                          'Enter your account email and we will send a 6-digit verification code.',
                          'បញ្ចូលអ៊ីមែលគណនីរបស់អ្នក ដើម្បីទទួលបានកូដ OTP ៦ ខ្ទង់។',
                        ),
                        _ForgotStep.verify => _t(
                          'Enter the 6-digit code sent to $_maskedEmail.',
                          'បញ្ចូលកូដ ៦ ខ្ទង់ដែលបានផ្ញើទៅ $_maskedEmail ។',
                        ),
                        _ForgotStep.reset => _t(
                          'Create a strong password to protect your Work-Mind account.',
                          'បង្កើតពាក្យសម្ងាត់រឹងមាំថ្មីសម្រាប់គណនី Work-Mind របស់អ្នក។',
                        ),
                      },
                      style: TextStyle(fontSize: 14, color: wm.textMuted),
                    ),
                    const SizedBox(height: 20),
                    _StepProgressRow(step: _step, isKm: _isKm),
                    const SizedBox(height: 22),

                    if (_step == _ForgotStep.email) ...[
                      TextFormField(
                        key: const ValueKey('forgot-email-field'),
                        controller: _email,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: InputDecoration(
                          labelText: _t('Email address', 'អាសយដ្ឋានអ៊ីមែល'),
                          prefixIcon: const Icon(Icons.mail_outline),
                        ),
                        validator: (v) =>
                            v == null ||
                                !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(v.trim())
                            ? _t(
                                'Enter a valid email address.',
                                'សូមបញ្ចូលអ៊ីមែលដែលត្រឹមត្រូវ។',
                              )
                            : null,
                        onFieldSubmitted: (_) => _sendOtp(),
                      ),
                    ] else if (_step == _ForgotStep.verify) ...[
                      TextFormField(
                        key: const ValueKey('forgot-otp-field'),
                        controller: _otp,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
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
                          labelText: _t(
                            '6-digit OTP code',
                            'លេខកូដ OTP ៦ ខ្ទង់',
                          ),
                          hintText: '000000',
                        ),
                        validator: (v) =>
                            v == null || v.trim().length != 6
                            ? _t(
                                'Enter the 6-digit verification code.',
                                'សូមបញ្ចូលលេខកូដ ៦ ខ្ទង់។',
                              )
                            : null,
                        onFieldSubmitted: (_) => _verifyOtp(),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _step = _ForgotStep.email;
                                    _error = null;
                                  }),
                            child: Text(_t('Change email', 'ប្តូរអ៊ីមែល')),
                          ),
                          TextButton(
                            key: const ValueKey('forgot-resend-btn'),
                            onPressed: (_busy || _cooldown > 0)
                                ? null
                                : _sendOtp,
                            child: Text(
                              _cooldown > 0
                                  ? _t(
                                      'Resend (${_cooldown}s)',
                                      'ផ្ញើម្តងទៀត (${_cooldown}s)',
                                    )
                                  : _t('Resend code', 'ផ្ញើកូដម្តងទៀត'),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      TextFormField(
                        key: const ValueKey('forgot-new-password'),
                        controller: _password,
                        enabled: !_busy,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: _t('New password', 'ពាក្យសម្ងាត់ថ្មី'),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return _t(
                              'Enter a new password.',
                              'សូមបញ្ចូលពាក្យសម្ងាត់ថ្មី។',
                            );
                          }
                          final strong =
                              v.length >= 8 &&
                              RegExp(r'[A-Z]').hasMatch(v) &&
                              RegExp(r'[a-z]').hasMatch(v) &&
                              RegExp(r'[0-9]').hasMatch(v) &&
                              RegExp(r'[^A-Za-z0-9\s]').hasMatch(v);
                          if (!strong) {
                            return _t(
                              'Use 8+ chars with uppercase, lowercase, number, and symbol.',
                              'ប្រើ 8+ តួអក្សរ រួមមាន អក្សរធំ អក្សរតូច លេខ និងនិមិត្តសញ្ញា។',
                            );
                          }
                          return null;
                        },
                      ),
                      PasswordStrengthMeter(password: _password.text),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const ValueKey('forgot-confirm-password'),
                        controller: _confirmation,
                        enabled: !_busy,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: _t(
                            'Confirm new password',
                            'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
                          ),
                          prefixIcon: const Icon(Icons.lock_outline),
                        ),
                        validator: (v) => v != _password.text
                            ? _t(
                                'Passwords do not match.',
                                'ពាក្យសម្ងាត់មិនដូចគ្នាទេ។',
                              )
                            : null,
                        onFieldSubmitted: (_) => _resetPassword(),
                      ),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: wm.dangerBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: wm.dangerBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: wm.dangerFg,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: wm.dangerFg,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),

                    BouncingInteractive(
                      onTap: _busy
                          ? null
                          : switch (_step) {
                              _ForgotStep.email => _sendOtp,
                              _ForgotStep.verify => _verifyOtp,
                              _ForgotStep.reset => _resetPassword,
                            },
                      child: Container(
                        key: const ValueKey('forgot-primary-btn'),
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: _busy
                                ? [
                                    brandPurple.withValues(alpha: 0.6),
                                    brandPurple.withValues(alpha: 0.6),
                                  ]
                                : [const Color(0xFF6B5CFF), brandPurple],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: brandPurple.withValues(alpha: 0.3),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  switch (_step) {
                                    _ForgotStep.email => _t(
                                      'Send OTP code',
                                      'ផ្ញើលេខកូដ OTP',
                                    ),
                                    _ForgotStep.verify => _t(
                                      'Verify OTP',
                                      'ផ្ទៀងផ្ទាត់ OTP',
                                    ),
                                    _ForgotStep.reset => _t(
                                      'Reset password',
                                      'កំណត់ពាក្យសម្ងាត់ថ្មី',
                                    ),
                                  },
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepProgressRow extends StatelessWidget {
  const _StepProgressRow({required this.step, required this.isKm});

  final _ForgotStep step;
  final bool isKm;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final items = [
      (_ForgotStep.email, isKm ? '១. អ៊ីមែល' : '1. Email'),
      (_ForgotStep.verify, isKm ? '២. OTP' : '2. Verify OTP'),
      (_ForgotStep.reset, isKm ? '៣. ពាក្យសម្ងាត់' : '3. Reset'),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              decoration: BoxDecoration(
                color: items[i].$1 == step
                    ? wm.brandSoftBg
                    : items[i].$1.index < step.index
                    ? wm.successBg
                    : wm.bgElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: items[i].$1 == step
                      ? wm.brand
                      : items[i].$1.index < step.index
                      ? wm.successBorder
                      : wm.border,
                ),
              ),
              child: Text(
                items[i].$2,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: items[i].$1 == step
                      ? wm.brandForeground
                      : items[i].$1.index < step.index
                      ? wm.successFg
                      : wm.textMuted,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
