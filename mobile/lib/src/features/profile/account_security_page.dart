import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../widgets/otp_verification_dialog.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/workspace_page_header.dart';
import '../auth/auth_screen.dart' show PasswordStrengthMeter;

enum AccountSecuritySection { email, password }

class AccountSecurityPage extends StatefulWidget {
  const AccountSecurityPage({
    super.key,
    required this.state,
    this.initialSection = AccountSecuritySection.email,
  });

  final AppState state;
  final AccountSecuritySection initialSection;

  @override
  State<AccountSecurityPage> createState() => _AccountSecurityPageState();
}

class _AccountSecurityPageState extends State<AccountSecurityPage> {
  final _emailForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();

  final _newEmail = TextEditingController();
  final _emailCurrentPassword = TextEditingController();

  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _busyEmail = false;
  bool _busyPassword = false;
  bool _obscureEmailPass = true;
  bool _obscurePass = true;
  String? _emailError;
  String? _passwordError;

  AppState get state => widget.state;
  bool get _isKm => state.isKhmer;
  String _t(String en, String km) => wmText(_isKm, en, km);

  @override
  void initState() {
    super.initState();
    _newPassword.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _newEmail.dispose();
    _emailCurrentPassword.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submitEmailChange() async {
    if (_busyEmail || _busyPassword || !_emailForm.currentState!.validate()) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busyEmail = true;
      _emailError = null;
    });

    try {
      final token = await requestAndVerifyAccountOtp(
        context,
        state: state,
        purpose: 'email_change',
        newEmail: _newEmail.text.trim(),
        currentPassword: _emailCurrentPassword.text,
        title: _t('Verify New Email', 'ផ្ទៀងផ្ទាត់អ៊ីមែលថ្មី'),
        onBeforeDialog: () {
          if (mounted) setState(() => _busyEmail = false);
        },
      );
      if (token == null || !mounted) return;
      setState(() => _busyEmail = true);

      await state.updateEmailWithOtp(
        newEmail: _newEmail.text.trim(),
        currentPassword: _emailCurrentPassword.text,
        otpVerificationToken: token,
      );
      if (!mounted) return;

      _newEmail.clear();
      _emailCurrentPassword.clear();
      await SweetAlert.success(
        context,
        title: _t('Email Updated!', 'បានប្តូរអ៊ីមែលជោគជ័យ!'),
        message: _t(
          'Your sign-in email has been updated and verified.',
          'អ៊ីមែលចូលគណនីរបស់អ្នកត្រូវបានប្តូរ និងផ្ទៀងផ្ទាត់រួចរាល់។',
        ),
      );
    } on ApiException catch (err) {
      if (mounted) setState(() => _emailError = err.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _emailError = _t(
            'Could not update email. Please try again.',
            'មិនអាចប្តូរអ៊ីមែលបានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyEmail = false);
    }
  }

  Future<void> _submitPasswordChange() async {
    if (_busyEmail || _busyPassword || !_passwordForm.currentState!.validate()) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busyPassword = true;
      _passwordError = null;
    });

    try {
      final token = await requestAndVerifyAccountOtp(
        context,
        state: state,
        purpose: 'password_change',
        currentPassword: _currentPassword.text,
        title: _t('Verify Password Change', 'ផ្ទៀងផ្ទាត់ការប្តូរពាក្យសម្ងាត់'),
        onBeforeDialog: () {
          if (mounted) setState(() => _busyPassword = false);
        },
      );
      if (token == null || !mounted) return;
      setState(() => _busyPassword = true);

      await state.updatePasswordWithOtp(
        currentPassword: _currentPassword.text,
        password: _newPassword.text,
        confirmation: _confirmPassword.text,
        otpVerificationToken: token,
      );
      if (!mounted) return;

      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      await SweetAlert.success(
        context,
        title: _t('Password Updated!', 'បានប្តូរពាក្យសម្ងាត់ជោគជ័យ!'),
        message: _t(
          'Your account password has been updated.',
          'ពាក្យសម្ងាត់គណនីរបស់អ្នកត្រូវបានកែប្រែរួចរាល់។',
        ),
      );
    } on ApiException catch (err) {
      if (mounted) setState(() => _passwordError = err.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _passwordError = _t(
            'Could not update password. Please try again.',
            'មិនអាចប្តូរពាក្យសម្ងាត់បានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final currentEmail = state.user?.email ?? '';

    return Scaffold(
      backgroundColor: wm.bgPrimary,
      appBar: AppBar(
        backgroundColor: wm.bgPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: const BackButton(key: ValueKey('security-back-btn')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: (_busyEmail || _busyPassword)
                  ? null
                  : () => setState(() => state.toggleLanguage()),
              child: Text(
                _isKm ? 'ខ្មែរ' : 'EN',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: wm.brandForeground,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkspacePageHeader(
                  eyebrow: _t('ACCOUNT SECURITY', 'សុវត្ថិភាពគណនី'),
                  title: _t('Email & Password', 'អ៊ីមែល និងពាក្យសម្ងាត់'),
                  subtitle: _t(
                    'All sensitive account updates are verified with a 6-digit email OTP',
                    'រាល់ការផ្លាស់ប្តូរព័ត៌មានសំខាន់ៗត្រូវផ្ទៀងផ្ទាត់ជាមួយកូដ OTP ៦ ខ្ទង់',
                  ),
                ),
                const SizedBox(height: 18),

                // Change Email Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: wm.cardDecoration(radius: 20, borderWidth: 1.1),
                  child: Form(
                    key: _emailForm,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.mail_solid,
                              size: 18,
                              color: wm.brandForeground,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _t(
                                  'Change Sign-In Email',
                                  'ប្តូរអ៊ីមែលចូលគណនី',
                                ),
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: wm.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t(
                            'Current email: $currentEmail',
                            'អ៊ីមែលបច្ចុប្បន្ន៖ $currentEmail',
                          ),
                          style: TextStyle(fontSize: 12.5, color: wm.textMuted),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('security-new-email'),
                          controller: _newEmail,
                          enabled: !_busyEmail && !_busyPassword,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: _fieldDecoration(
                            context,
                            label: _t('New email address', 'អ៊ីមែលថ្មី'),
                            hint: 'new-email@example.com',
                            icon: CupertinoIcons.envelope_badge,
                          ),
                          validator: (v) {
                            final trimmed = (v ?? '').trim();
                            if (!RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(trimmed)) {
                              return _t(
                                'Enter a valid email address.',
                                'សូមបញ្ចូលអ៊ីមែលត្រឹមត្រូវ។',
                              );
                            }
                            if (trimmed.toLowerCase() ==
                                currentEmail.toLowerCase()) {
                              return _t(
                                'Enter a different email address.',
                                'សូមបញ្ចូលអ៊ីមែលថ្មីខុសពីអ៊ីមែលបច្ចុប្បន្ន។',
                              );
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('security-email-current-password'),
                          controller: _emailCurrentPassword,
                          enabled: !_busyEmail && !_busyPassword,
                          obscureText: _obscureEmailPass,
                          decoration: _fieldDecoration(
                            context,
                            label: _t('Current password', 'ពាក្យសម្ងាត់បច្ចុប្បន្ន'),
                            hint: '••••••••',
                            icon: CupertinoIcons.lock_fill,
                            suffix: IconButton(
                              onPressed: () => setState(
                                () => _obscureEmailPass = !_obscureEmailPass,
                              ),
                              icon: Icon(
                                _obscureEmailPass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.isEmpty)
                              ? _t(
                                  'Enter your current password.',
                                  'សូមបញ្ចូលពាក្យសម្ងាត់បច្ចុប្បន្ន។',
                                )
                              : null,
                        ),
                        if (_emailError != null) ...[
                          const SizedBox(height: 12),
                          _ErrorBox(message: _emailError!),
                        ],
                        const SizedBox(height: 14),
                        WorkMindGradientButton(
                          key: const ValueKey('security-update-email-btn'),
                          label: _busyEmail
                              ? _t('Verifying…', 'កំពុងផ្ទៀងផ្ទាត់…')
                              : _t(
                                  'Verify OTP & Update Email',
                                  'ផ្ទៀងផ្ទាត់ OTP & ប្តូរអ៊ីមែល',
                                ),
                          palette: WorkMindModalPalette.brand,
                          busy: _busyEmail,
                          onTap: (_busyEmail || _busyPassword)
                              ? null
                              : _submitEmailChange,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Change Password Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: wm.cardDecoration(radius: 20, borderWidth: 1.1),
                  child: Form(
                    key: _passwordForm,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.lock_shield_fill,
                              size: 18,
                              color: wm.brandForeground,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _t('Change Password', 'ប្តូរពាក្យសម្ងាត់'),
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: wm.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t(
                            'We will send a 6-digit OTP to $currentEmail.',
                            'យើងនឹងផ្ញើកូដ OTP ៦ ខ្ទង់ទៅ $currentEmail ។',
                          ),
                          style: TextStyle(fontSize: 12.5, color: wm.textMuted),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          key: const ValueKey('security-current-password'),
                          controller: _currentPassword,
                          enabled: !_busyEmail && !_busyPassword,
                          obscureText: _obscurePass,
                          decoration: _fieldDecoration(
                            context,
                            label: _t('Current password', 'ពាក្យសម្ងាត់បច្ចុប្បន្ន'),
                            hint: '••••••••',
                            icon: CupertinoIcons.lock,
                            suffix: IconButton(
                              onPressed: () => setState(
                                () => _obscurePass = !_obscurePass,
                              ),
                              icon: Icon(
                                _obscurePass
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.isEmpty)
                              ? _t(
                                  'Enter your current password.',
                                  'សូមបញ្ចូលពាក្យសម្ងាត់បច្ចុប្បន្ន។',
                                )
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('security-new-password'),
                          controller: _newPassword,
                          enabled: !_busyEmail && !_busyPassword,
                          obscureText: _obscurePass,
                          decoration: _fieldDecoration(
                            context,
                            label: _t('New password', 'ពាក្យសម្ងាត់ថ្មី'),
                            hint: '••••••••',
                            icon: CupertinoIcons.lock_fill,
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
                        PasswordStrengthMeter(password: _newPassword.text),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('security-confirm-password'),
                          controller: _confirmPassword,
                          enabled: !_busyEmail && !_busyPassword,
                          obscureText: _obscurePass,
                          decoration: _fieldDecoration(
                            context,
                            label: _t(
                              'Confirm new password',
                              'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
                            ),
                            hint: '••••••••',
                            icon: CupertinoIcons.lock_fill,
                          ),
                          validator: (v) => v != _newPassword.text
                              ? _t(
                                  'Passwords do not match.',
                                  'ពាក្យសម្ងាត់មិនដូចគ្នាទេ។',
                                )
                              : null,
                        ),
                        if (_passwordError != null) ...[
                          const SizedBox(height: 12),
                          _ErrorBox(message: _passwordError!),
                        ],
                        const SizedBox(height: 14),
                        WorkMindGradientButton(
                          key: const ValueKey('security-update-password-btn'),
                          label: _busyPassword
                              ? _t('Verifying…', 'កំពុងផ្ទៀងផ្ទាត់…')
                              : _t(
                                  'Verify OTP & Update Password',
                                  'ផ្ទៀងផ្ទាត់ OTP & ប្តូរពាក្យសម្ងាត់',
                                ),
                          palette: WorkMindModalPalette.info,
                          busy: _busyPassword,
                          onTap: (_busyEmail || _busyPassword)
                              ? null
                              : _submitPasswordChange,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    final wm = context.wm;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: wm.inputFill,
      prefixIcon: Icon(icon, size: 17, color: wm.brandForeground),
      suffixIcon: suffix,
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
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: wm.dangerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: wm.dangerBorder),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: wm.dangerFg,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
