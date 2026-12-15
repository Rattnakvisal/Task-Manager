import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app.dart';
import '../../models/app_user.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../widgets/profile_photo_sheet.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/workspace_page_header.dart';
import 'account_security_page.dart';
import 'edit_profile_page.dart';
import '../notifications/notifications_page.dart';
import '../nova/nova_ai_sheet.dart';
import '../onboarding/onboarding_screen.dart';
import '../onboarding/workspace_onboarding_screen.dart';

part 'profile_detail_widgets.dart';
part 'profile_details_screen.dart';
part 'profile_hero_card.dart';
part 'profile_menu_widgets.dart';
part 'profile_preference_widgets.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.state,
    required this.onOpenFocus,
    this.onOpenNotifications,
  });

  final AppState state;
  final VoidCallback onOpenFocus;
  final VoidCallback? onOpenNotifications;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _signingOut = false;

  AppState get state => widget.state;
  bool get _isKm => state.isKhmer;
  String _t(String en, String km) => _isKm ? km : en;

  Future<void> _pickPhoto() async {
    final updated = await showProfilePhotoOptionsModal(context, state: state);
    if (updated && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (state.user?.profile.avatarUrl?.isNotEmpty ?? false)
                ? _t('Profile photo updated.', 'បានអាប់ដេតរូបភាពប្រវត្តិរូប។')
                : _t('Profile photo removed.', 'បានលុបរូបភាពប្រវត្តិរូប។'),
          ),
        ),
      );
    }
  }

  void _openNotifications() {
    if (widget.onOpenNotifications != null) {
      widget.onOpenNotifications!();
      return;
    }
    unawaited(state.loadAlerts());
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsPage(state: state, onOpenTask: (_) {}),
      ),
    );
  }

  Future<void> _editProfile({String? focusSection}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            EditProfilePage(state: state, initialFocusSection: focusSection),
      ),
    );
    if (saved == true && mounted) {
      await SweetAlert.success(
        context,
        title: _t('Profile Updated!', 'បានកែប្រែប្រវត្តិរូប!'),
        message: _t(
          'Your profile details have been updated across your account.',
          'ព័ត៌មានប្រវត្តិរូបរបស់អ្នកត្រូវបានអាប់ដេតលើគណនីរបស់អ្នករួចរាល់។',
        ),
      );
    }
  }

  Future<void> _openWorkspaceSetup({int initialStep = 0}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WorkspaceOnboardingScreen(
          state: state,
          allowDismiss: true,
          initialStep: initialStep,
        ),
      ),
    );
    if (saved == true && mounted) {
      await SweetAlert.success(
        context,
        title: _t('Workspace Profile Saved!', 'បានរក្សាទុកព័ត៌មានប្រវត្តិរូប!'),
        message: _t(
          'Your personal, work, study, and Nova AI preferences are now synced.',
          'ព័ត៌មានផ្ទាល់ខ្លួន ការងារ ការសិក្សា និង Nova AI ត្រូវបានធ្វើសមកាលកម្មរួចរាល់។',
        ),
      );
    }
  }

  Future<void> _openManageProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfileDetailsScreen(
          state: state,
          onEditProfile: ({String? section}) =>
              _editProfile(focusSection: section),
          onOpenSetupStep: (step) => _openWorkspaceSetup(initialStep: step),
        ),
      ),
    );
  }

  Future<void> _openAccountSecurity() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AccountSecurityPage(state: state),
      ),
    );
  }

  Future<void> _showDataSession() => showWorkMindModalCard<void>(
    context,
    barrierLabel: _t('Data & Session', 'ទិន្នន័យ និង Session'),
    builder: (ctx) => WorkMindModalCard(
      badgeLabel: _t('PRIVACY & SESSION', 'ឯកជនភាព និង SESSION'),
      title: _t('Data & Session', 'ទិន្នន័យ និង Session'),
      subtitle: _t(
        'Your active account and encrypted session details.',
        'ព័ត៌មានគណនីដែលកំពុងប្រើ និងសុវត្ថិភាព Session របស់អ្នក។',
      ),
      icon: CupertinoIcons.lock_shield_fill,
      palette: WorkMindModalPalette.success,
      maxWidth: 380,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _InfoBanner(
            icon: CupertinoIcons.lock_shield_fill,
            color: const Color(0xFF10B981),
            title: _t(
              'Encrypted Session Storage',
              'ការរក្សាទុក Session ដោយអ៊ិនគ្រីប',
            ),
            subtitle: _t(
              'Your access token is stored securely using Keychain / Keystore and sent only over authenticated requests.',
              'Access token របស់អ្នកត្រូវបានរក្សាទុកដោយសុវត្ថិភាពក្នុង Keychain / Keystore។',
            ),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (innerCtx) {
              final wm = innerCtx.wm;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: wm.subtleDecoration(radius: 18),
                child: Column(
                  children: [
                    _SheetDetailRow(
                      label: _t('Account Holder', 'ម្ចាស់គណនី'),
                      value: state.user?.name ?? _t('User', 'អ្នកប្រើប្រាស់'),
                    ),
                    Divider(height: 20, color: wm.border),
                    _SheetDetailRow(
                      label: _t('Email', 'អ៊ីមែល'),
                      value:
                          state.user?.email ??
                          _t('Not signed in', 'មិនទាន់ចូល'),
                    ),
                    Divider(height: 20, color: wm.border),
                    _SheetDetailRow(
                      label: _t('Account ID', 'លេខសម្គាល់គណនី'),
                      value: state.user != null ? '#${state.user!.id}' : '—',
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      footer: WorkMindGradientButton(
        label: _t('Got It', 'យល់ព្រម'),
        palette: WorkMindModalPalette.success,
        onTap: () => Navigator.of(ctx).pop(),
      ),
    ),
  );

  Future<void> _replayTour() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => OnboardingScreen(
          state: state,
          onGetStarted: () => Navigator.of(routeContext).pop(),
          onSignIn: () => Navigator.of(routeContext).pop(),
        ),
      ),
    );
  }

  String _themeLabel(String theme) => switch (theme) {
    'dark' => _t('Dark', 'ងងឹត (Dark)'),
    'light' => _t('Light', 'ភ្លឺ (Light)'),
    _ => _t('System', 'តាមប្រព័ន្ធ'),
  };

  Future<void> _cycleOrPickTheme() async {
    final current = state.themePreference;
    final chosen = await showWorkMindModalCard<String>(
      context,
      barrierLabel: _t('Appearance', 'រូបរាង (Theme)'),
      builder: (ctx) => WorkMindModalCard(
        badgeLabel: _t('APPEARANCE', 'រូបរាងកម្មវិធី'),
        title: _t('Choose Theme', 'ជ្រើសរើសរូបរាង'),
        subtitle: _t(
          'Synced automatically across your Work-Mind web and mobile workspace.',
          'រូបរាងនេះត្រូវបាន Sync ដោយស្វ័យប្រវត្តិរវាង Web និង Mobile ។',
        ),
        icon: current == 'dark'
            ? CupertinoIcons.moon_stars_fill
            : CupertinoIcons.sun_max_fill,
        palette: WorkMindModalPalette.brand,
        maxWidth: 390,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeOptionCard(
              id: 'light',
              title: _t('Light Mode', 'ផ្ទៃភ្លឺ (Light)'),
              subtitle: _t(
                'Crisp porcelain studio canvas & high-contrast cards',
                'ផ្ទៃភ្លឺស្អាត ច្បាស់ និងងាយស្រួលអាននៅពេលថ្ងៃ',
              ),
              icon: CupertinoIcons.sun_max_fill,
              previewBg: const Color(0xFFF3F5FA),
              previewCard: Colors.white,
              previewText: const Color(0xFF0F172A),
              selected: current == 'light',
              onTap: () => Navigator.pop(ctx, 'light'),
            ),
            const SizedBox(height: 10),
            _ThemeOptionCard(
              id: 'dark',
              title: _t('Dark Mode', 'ផ្ទៃងងឹត (Dark)'),
              subtitle: _t(
                'Deep obsidian slate for comfortable low-light focus',
                'ផ្ទៃងងឹតជួយការពារភ្នែក និងផ្តោតអារម្មណ៍បានល្អ',
              ),
              icon: CupertinoIcons.moon_fill,
              previewBg: const Color(0xFF080C16),
              previewCard: const Color(0xFF111827),
              previewText: const Color(0xFFF8FAFC),
              selected: current == 'dark',
              onTap: () => Navigator.pop(ctx, 'dark'),
            ),
            const SizedBox(height: 10),
            _ThemeOptionCard(
              id: 'system',
              title: _t('System default', 'តាមប្រព័ន្ធ (System)'),
              subtitle: _t(
                'Automatically adapts to your device appearance',
                'ផ្លាស់ប្តូរដោយស្វ័យប្រវត្តិតាមការកំណត់ទូរស័ព្ទ',
              ),
              icon: CupertinoIcons.device_phone_portrait,
              previewBg: const Color(0xFFE2E8F0),
              previewCard: const Color(0xFF1E293B),
              previewText: const Color(0xFFA5B4FC),
              splitPreview: true,
              selected: current == 'system',
              onTap: () => Navigator.pop(ctx, 'system'),
            ),
          ],
        ),
        footer: WorkMindSecondaryButton(
          label: _t('Close', 'បិទ'),
          onTap: () => Navigator.pop(ctx),
        ),
      ),
    );
    if (chosen != null) {
      await state.setThemePreference(chosen);
    }
  }

  Future<void> _showAbout() => SweetAlert.info(
    context,
    title: 'Work-Mind Mobile',
    message: _t(
      'Stay organized with structured tasks, daily focus timers, and streak tracking across your account.',
      'រៀបចំការងារ តាមដានកាលវិភាគ កម្មវិធីកំណត់ម៉ោងផ្តោតអារម្មណ៍ និងស្ថិតិប្រចាំថ្ងៃក្នុងគណនីរបស់អ្នក។',
    ),
    confirmText: _t('Got It', 'យល់ព្រម'),
  );

  Future<void> _logout() async {
    if (_signingOut) return;
    final confirmed = await showWorkMindConfirmDialog(
      context,
      badgeLabel: _t('SIGN OUT', 'ចាកចេញ'),
      title: _t('Sign Out?', 'តើអ្នកចង់ចាកចេញមែនទេ?'),
      message: _t(
        'You will need to sign back in to access your tasks and account.',
        'អ្នកនឹងត្រូវចូលគណនីម្តងទៀតដើម្បីប្រើប្រាស់កិច្ចការ និងគណនីរបស់អ្នក។',
      ),
      icon: CupertinoIcons.square_arrow_right,
      palette: WorkMindModalPalette.rose,
      confirmText: _t('Sign Out', 'Sign Out'),
      cancelText: _t('Cancel', 'បោះបង់'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await state.logout();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Could not sign out right now. Please try again.',
                'មិនអាចចាកចេញបានទេឥឡូវនេះ។ សូមព្យាយាមម្តងទៀត។',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final user = state.user;
        final profile = user?.profile ?? const UserProfileData();
        final email = user?.email ?? _t('No email available', 'មិនមានអ៊ីមែល');
        final unreadCount = state.unreadAlertCount + state.unreadReminderCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            WorkspacePageHeader(
              eyebrow: _t('SETTINGS & ACCOUNT', 'ការកំណត់ និងគណនី'),
              title: _t('Profile', 'ប្រវត្តិរូប'),
              subtitle: _t(
                'Manage your account and preferences',
                'គ្រប់គ្រងគណនី និងការកំណត់របស់អ្នក',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WorkspaceHeaderCircleButton(
                    key: const ValueKey('profile-setup-action'),
                    icon: CupertinoIcons.slider_horizontal_3,
                    semanticLabel: _t(
                      'Workspace & profile setup',
                      'រៀបចំប្រវត្តិរូប និង Nova AI',
                    ),
                    onTap: () => _openWorkspaceSetup(initialStep: 0),
                  ),
                  const SizedBox(width: 8),
                  WorkspaceHeaderCircleButton(
                    key: const ValueKey('profile-notification-bell'),
                    icon: unreadCount > 0
                        ? CupertinoIcons.bell_fill
                        : CupertinoIcons.bell,
                    badgeCount: unreadCount,
                    semanticLabel: _t('Notifications', 'ការជូនដំណឹង'),
                    onTap: _openNotifications,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _ProfileIdentityCard(
              name: user?.name ?? 'Work-Mind User',
              avatarUrl: profile.avatarUrl,
              email: email,
              onTap: _openManageProfile,
              onPickPhoto: _pickPhoto,
            ),
            const SizedBox(height: 20),
            _MinimalMenuGroup(
              title: _t('Account', 'គណនី'),
              items: [
                _MinimalMenuRowData(
                  icon: CupertinoIcons.person_crop_circle,
                  title: _t('Manage Profile', 'គ្រប់គ្រងប្រវត្តិរូប'),
                  trailingText:
                      profile.hasExtendedDetails &&
                          profile.completionPercentage != null
                      ? '${profile.completionPercentage}%'
                      : null,
                  onTap: _openManageProfile,
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.lock,
                  title: _t('Edit profile', 'កែប្រែឈ្មោះគណនី'),
                  onTap: _editProfile,
                ),
                _MinimalMenuRowData(
                  rowKey: const ValueKey('profile-account-security'),
                  icon: CupertinoIcons.lock_shield,
                  title: _t('Email & password', 'អ៊ីមែល និងពាក្យសម្ងាត់'),
                  onTap: _openAccountSecurity,
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.bell,
                  title: _t('Notifications', 'ការជូនដំណឹង'),
                  trailingText: unreadCount > 0 ? '$unreadCount' : null,
                  onTap: _openNotifications,
                ),
                _MinimalMenuRowData(
                  rowKey: const ValueKey('profile-language-toggle'),
                  icon: CupertinoIcons.globe,
                  title: _t('Language', 'ភាសា'),
                  trailingText: _isKm ? 'ខ្មែរ' : 'English',
                  onTap: state.toggleLanguage,
                ),
                _MinimalMenuRowData(
                  rowKey: const ValueKey('profile-theme-toggle'),
                  icon: state.themePreference == 'dark'
                      ? CupertinoIcons.moon_fill
                      : CupertinoIcons.sun_max,
                  title: _t('Appearance', 'រូបរាង (Theme)'),
                  trailingText: _themeLabel(state.themePreference),
                  onTap: _cycleOrPickTheme,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _MinimalMenuGroup(
              title: _t('Preferences', 'ចំណូលចិត្ត'),
              items: [
                _MinimalMenuRowData(
                  icon: CupertinoIcons.sparkles,
                  title: _t('Nova AI Copilot', 'ជំនួយការ Nova AI'),
                  onTap: () => showNovaAiSheet(context, state: state),
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.slider_horizontal_3,
                  title: _t(
                    'Workspace & profile setup',
                    'រៀបចំប្រវត្តិរូប និង Nova AI',
                  ),
                  onTap: () => _openWorkspaceSetup(initialStep: 0),
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.timer,
                  title: _t('Focus Session', 'កម្មវិធីផ្តោតអារម្មណ៍'),
                  onTap: widget.onOpenFocus,
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.sparkles,
                  title: _t('App tour', 'ណែនាំអំពីកម្មវិធី'),
                  onTap: _replayTour,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _MinimalMenuGroup(
              title: _t('Support', 'ជំនួយ និងសុវត្ថិភាព'),
              items: [
                _MinimalMenuRowData(
                  icon: CupertinoIcons.doc_text,
                  title: _t('About Work-Mind', 'អំពី Work-Mind'),
                  onTap: _showAbout,
                ),
                _MinimalMenuRowData(
                  icon: CupertinoIcons.question_circle,
                  title: _t('Data & session', 'ទិន្នន័យ និង Session'),
                  onTap: _showDataSession,
                ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _signingOut ? null : _logout,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: context.wm.dangerFg,
                backgroundColor: context.wm.bgElevated,
                side: BorderSide(color: context.wm.dangerBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(CupertinoIcons.square_arrow_right, size: 19),
              label: Text(
                _signingOut
                    ? _t('Signing out…', 'កំពុងចាកចេញ…')
                    : _t('Sign Out', 'Sign Out'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                _t(
                  'Work-Mind · Personal Account',
                  'Work-Mind · គណនីផ្ទាល់ខ្លួន',
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: context.wm.textFaint,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
