import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../widgets/motion.dart';
import 'forgot_password_screen.dart';

part 'auth_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.state,
    this.initialRegister = false,
    this.onBackToOnboarding,
  });
  final AppState state;
  final bool initialRegister;
  final VoidCallback? onBackToOnboarding;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late bool _register = widget.initialRegister;
  bool _busy = false, _obscure = true;
  bool _shakeTrigger = false;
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
    if (_register && mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_onStateChanged);
      widget.state.addListener(_onStateChanged);
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _password.removeListener(_onPasswordChanged);
    for (final controller in [_name, _email, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      setState(() => _shakeTrigger = !_shakeTrigger);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.state.authenticate(
        email: _email.text,
        password: _password.text,
        name: _register ? _name.text : null,
        confirmation: _confirmation.text,
      );
    } catch (error) {
      if (mounted) {
        HapticFeedback.heavyImpact();
        setState(() {
          _shakeTrigger = !_shakeTrigger;
          _error = error is ApiException
              ? error.message
              : _t(
                  'Could not sign in. Please try again.',
                  'មិនអាចចូលគណនីបានទេ។ សូមព្យាយាមម្តងទៀត។',
                );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggleMode(bool register) {
    if (_busy || _register == register) return;
    setState(() {
      _register = register;
      _error = null;
      _form.currentState?.reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Scaffold(
      backgroundColor: wm.bgPrimary,
      body: Stack(
        children: [
          // Ambient Mesh Glow Orbs in background
          Positioned(
            top: -70,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    wm.brand.withValues(alpha: wm.isDark ? 0.22 : 0.14),
                    wm.brand.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF3864ED)
                        .withValues(alpha: wm.isDark ? 0.18 : 0.12),
                    const Color(0xFF3864ED).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ShakeWidget(
                    shakeTrigger: _shakeTrigger,
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (widget.onBackToOnboarding != null)
                                InkWell(
                                  key: const ValueKey('auth-back-to-onboarding'),
                                  onTap: _busy ? null : widget.onBackToOnboarding,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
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
                                        const SizedBox(width: 5),
                                        Text(
                                          _t('Tour', 'ការណែនាំ'),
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
                                key: const ValueKey('auth-language-toggle'),
                                onTap: _busy
                                    ? null
                                    : () {
                                        HapticFeedback.selectionClick();
                                        widget.state.toggleLanguage();
                                      },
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
                          const SizedBox(height: 16),
                          // Floating 3D Logo Header with levitation
                          FloatingLevitation(
                            distance: 4.0,
                            duration: const Duration(milliseconds: 2400),
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: brandPurple.withValues(alpha: 0.28),
                                    blurRadius: 18,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Image.asset(
                                  'assets/logo/app_logo.png',
                                  semanticLabel: 'Work-Mind logo',
                                  width: 72,
                                  height: 72,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Container(
                                    color: brandPurple,
                                    child: const Icon(
                                      Icons.task_alt_rounded,
                                      color: Colors.white,
                                      size: 38,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Sliding Pill Segmented Selector: [ Sign In | Create Account ]
                          _AuthSegmentedSelector(
                            isRegister: _register,
                            isKm: _isKm,
                            onChanged: _toggleMode,
                          ),
                          const SizedBox(height: 24),

                          // Animated Header with smooth cross-fade & slide
                          AnimatedSwitcher(
                            duration: motionDuration(context, 260),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.08),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: KeyedSubtree(
                              key: ValueKey('$_register-$_isKm'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _register
                                        ? _t(
                                            'Make room for\nwhat matters.',
                                            'រៀបចំកន្លែងសម្រាប់\nអ្វីដែលសំខាន់។',
                                          )
                                        : _t(
                                            'A little focus.\nA lot of progress.',
                                            'ការផ្តោតអារម្មណ៍បន្តិច.\nផ្លែផ្កាជាច្រើន។',
                                          ),
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                      color: wm.textPrimary,
                                      letterSpacing: -0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _register
                                        ? _t(
                                            'Create your account and organize your daily work.',
                                            'បង្កើតគណនីរបស់អ្នក និងរៀបចំការងារប្រចាំថ្ងៃ។',
                                          )
                                        : _t(
                                            'Welcome back. Let’s plan a productive day.',
                                            'សូមស្វាគមន៍ត្រឡប់មកវិញ។ តោះរៀបចំថ្ងៃដ៏មានផលិតភាព។',
                                          ),
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: wm.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Full Name Field (Animated Expansion for Register)
                          AnimatedCrossFade(
                            firstChild: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: TextFormField(
                                controller: _name,
                                enabled: !_busy,
                                textCapitalization: TextCapitalization.words,
                                autofillHints: const [AutofillHints.name],
                                decoration: InputDecoration(
                                  labelText: _t('Full name', 'ឈ្មោះពេញ'),
                                  prefixIcon: const Icon(Icons.person_outline),
                                ),
                                validator: (v) =>
                                    _register && (v == null || v.trim().isEmpty)
                                    ? _t('Enter your name.', 'សូមបញ្ចូលឈ្មោះរបស់អ្នក។')
                                    : null,
                              ),
                            ),
                            secondChild: const SizedBox.shrink(),
                            crossFadeState: _register
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            duration: motionDuration(context, 260),
                          ),

                          // Email Address Field
                          TextFormField(
                            controller: _email,
                            enabled: !_busy,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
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
                          ),
                          const SizedBox(height: 16),

                          // Password Field
                          TextFormField(
                            controller: _password,
                            enabled: !_busy,
                            obscureText: _obscure,
                            autofillHints: [
                              _register
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              labelText: _t('Password', 'ពាក្យសម្ងាត់'),
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                tooltip: _obscure
                                    ? _t('Show password', 'បង្ហាញពាក្យសម្ងាត់')
                                    : _t('Hide password', 'លាក់ពាក្យសម្ងាត់'),
                                icon: AnimatedRotation(
                                  turns: _obscure ? 0.0 : 0.5,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return _t(
                                  'Enter your password.',
                                  'សូមបញ្ចូលពាក្យសម្ងាត់។',
                                );
                              }
                              if (_register) {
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
                              }
                              return null;
                            },
                            onFieldSubmitted: (_) {
                              if (!_register && !_busy) _submit();
                            },
                          ),

                          // Password Strength Meter (Animated during registration)
                          if (_register)
                            PasswordStrengthMeter(password: _password.text),

                          if (!_register)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                key: const ValueKey('auth-forgot-password-btn'),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final updatedEmail =
                                            await Navigator.of(
                                              context,
                                            ).push<String>(
                                              MaterialPageRoute<String>(
                                                builder: (_) =>
                                                    ForgotPasswordScreen(
                                                      state: widget.state,
                                                      initialEmail:
                                                          _email.text.trim(),
                                                    ),
                                              ),
                                            );
                                        if (updatedEmail != null &&
                                            updatedEmail.isNotEmpty &&
                                            mounted) {
                                          _email.text = updatedEmail;
                                          _password.clear();
                                        }
                                      },
                                child: Text(
                                  _t(
                                    'Forgot password?',
                                    'ភ្លេចពាក្យសម្ងាត់?',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: wm.brandForeground,
                                  ),
                                ),
                              ),
                            ),

                          // Confirm Password Field (Animated Expansion)
                          AnimatedCrossFade(
                            firstChild: Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: TextFormField(
                                controller: _confirmation,
                                enabled: !_busy,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: _t(
                                    'Confirm password',
                                    'បញ្ជាក់ពាក្យសម្ងាត់',
                                  ),
                                  prefixIcon: const Icon(Icons.lock_outline),
                                ),
                                validator: (v) =>
                                    _register && (v != _password.text)
                                    ? _t(
                                        'Passwords do not match.',
                                        'ពាក្យសម្ងាត់មិនដូចគ្នាទេ។',
                                      )
                                    : null,
                                onFieldSubmitted: (_) {
                                  if (!_busy) _submit();
                                },
                              ),
                            ),
                            secondChild: const SizedBox.shrink(),
                            crossFadeState: _register
                                ? CrossFadeState.showFirst
                                : CrossFadeState.showSecond,
                            duration: motionDuration(context, 260),
                          ),

                          // Animated Error Box
                          AnimatedSize(
                            duration: motionDuration(context, 220),
                            child: _error == null
                                ? const SizedBox.shrink()
                                : Container(
                                    margin: const EdgeInsets.only(top: 16),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: wm.dangerBg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: wm.dangerBorder,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.error_outline_rounded,
                                          color: wm.dangerFg,
                                          size: 20,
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
                          ),
                          const SizedBox(height: 24),

                          // Submit Button with Bouncing Interactive & Gradient Glow
                          BouncingInteractive(
                            onTap: _busy ? null : _submit,
                            scaleFactor: 0.96,
                            child: Container(
                              width: double.infinity,
                              height: 54,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: _busy
                                      ? [
                                          brandPurple.withValues(alpha: 0.6),
                                          brandPurple.withValues(alpha: 0.6),
                                        ]
                                      : [const Color(0xFF6B5CFF), brandPurple],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: brandPurple.withValues(alpha: 0.35),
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
                                        _register
                                            ? _t(
                                                'Create account',
                                                'បង្កើតគណនី',
                                              )
                                            : _t('Sign in', 'ចូលគណនី'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Switch Mode Text Button
                          Center(
                            child: BouncingInteractive(
                              onTap: _busy
                                  ? null
                                  : () => _toggleMode(!_register),
                              scaleFactor: 0.95,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: Text(
                                  _register
                                      ? _t(
                                          'Already have an account? Sign in',
                                          'មានគណនីរួចហើយមែនទេ? ចូលគណនី',
                                        )
                                      : _t(
                                          'New here? Create an account',
                                          'អ្នកប្រើប្រាស់ថ្មី? បង្កើតគណនី',
                                        ),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: wm.brandForeground,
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
          ),
        ],
      ),
    );
  }
}

// Sliding Segmented Tab Pill Selector
