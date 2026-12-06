import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../widgets/profile_photo_sheet.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/user_avatar.dart';
import '../widgets/workspace_page_header.dart';
import 'edit_profile_page.dart';
import 'notifications_page.dart';
import 'nova_ai_sheet.dart';
import 'onboarding_screen.dart';
import 'workspace_onboarding_screen.dart';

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
        builder: (_) => NotificationsPage(
          state: state,
          onOpenTask: (_) {},
        ),
      ),
    );
  }

  Future<void> _editProfile({String? focusSection}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EditProfilePage(
          state: state,
          initialFocusSection: focusSection,
        ),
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
        title: _t(
          'Workspace Profile Saved!',
          'បានរក្សាទុកព័ត៌មានប្រវត្តិរូប!',
        ),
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
                          state.user?.email ?? _t('Not signed in', 'មិនទាន់ចូល'),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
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
                  trailingText: profile.hasExtendedDetails &&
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

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({
    required this.name,
    required this.email,
    required this.onTap,
    required this.onPickPhoto,
    this.avatarUrl,
  });

  final String name;
  final String? avatarUrl;
  final String email;
  final VoidCallback onTap;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      decoration: wm.cardDecoration(radius: 18, borderWidth: 1.0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                UserAvatar(
                  name: name,
                  avatarUrl: avatarUrl,
                  size: 56,
                  showCameraBadge: true,
                  showShadow: true,
                  onTap: onPickPhoto,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: wm.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: wm.textMuted,
                        ),
                      ),
                    ],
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

class _MinimalMenuRowData {
  const _MinimalMenuRowData({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.rowKey,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final Key? rowKey;
}

class _MinimalMenuGroup extends StatelessWidget {
  const _MinimalMenuGroup({required this.title, required this.items});

  final String title;
  final List<_MinimalMenuRowData> items;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: wm.textMuted,
            ),
          ),
        ),
        Container(
          decoration: wm.cardDecoration(radius: 18, borderWidth: 1.0),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: wm.divider,
                  ),
                _MinimalMenuRow(data: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MinimalMenuRow extends StatelessWidget {
  const _MinimalMenuRow({required this.data});

  final _MinimalMenuRowData data;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: data.rowKey,
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14.5),
          child: Row(
            children: [
              Icon(
                data.icon,
                size: 20,
                color: wm.textPrimary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: wm.textPrimary,
                  ),
                ),
              ),
              if (data.trailingText != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: Text(
                    data.trailingText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: wm.textMuted,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Icon(
                CupertinoIcons.arrow_right,
                size: 15,
                color: wm.textFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dedicated full-information screen reached from `Manage Profile` so all
/// Account, Personal, Work, Study, Skills, and Nova AI fields are displayed
/// Modern studio-style Manage Profile page with interactive photo picker,
/// activity snapshot stats, section filter tabs, and complete profile details.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({
    super.key,
    required this.state,
    required this.onEditProfile,
    required this.onOpenSetupStep,
  });

  final AppState state;
  final Future<void> Function({String? section}) onEditProfile;
  final Future<void> Function(int step) onOpenSetupStep;

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  String _selectedTab = 'all';

  AppState get state => widget.state;

  Future<void> _openPhotoPicker() async {
    final changed = await showProfilePhotoOptionsModal(context, state: state);
    if (changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (state.user?.profile.avatarUrl?.isNotEmpty ?? false)
                ? (state.isKhmer
                      ? 'បានអាប់ដេតរូបភាពប្រវត្តិរូប។'
                      : 'Profile photo updated.')
                : (state.isKhmer
                      ? 'បានលុបរូបភាពប្រវត្តិរូប។'
                      : 'Profile photo removed.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final isKm = state.isKhmer;
        String t(String en, String km) => isKm ? km : en;
        final notSet = t('Not set', 'មិនទាន់បំពេញ');

        final user = state.user;
        final profile = user?.profile ?? const UserProfileData();
        final aiPreference = user?.aiPreference;
        final email = user?.email ?? t('No email available', 'មិនមានអ៊ីមែល');
        final totalTasks = state.tasks.length;
        final completedTasks = state.tasks.where((t) => t.completed).length;
        final streakCount = state.streak.streakCount > 0
            ? state.streak.streakCount
            : (user?.syncSummary.currentStreak ?? 0);
        final sectionLabels = profile.profileSections
            .map(
              (section) =>
                  WorkspaceProfileOptions.labelFor(
                    WorkspaceProfileOptions.profileSections,
                    section,
                    khmer: isKm,
                  ) ??
                  section,
            )
            .toList();

        final showPersonal = _selectedTab == 'all' || _selectedTab == 'personal';
        final showWorkStudy =
            _selectedTab == 'all' || _selectedTab == 'work_study';
        final showSkillsAi =
            _selectedTab == 'all' || _selectedTab == 'skills_ai';

        final wm = context.wm;
        return Scaffold(
          backgroundColor: wm.bgPrimary,
          appBar: AppBar(
            backgroundColor: wm.bgPrimary,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: const BackButton(key: ValueKey('manage-profile-back')),
            title: Text(
              t('Manage Profile', 'គ្រប់គ្រងប្រវត្តិរូប'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: wm.textPrimary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => widget.onEditProfile(),
                child: Text(
                  t('Edit profile', 'កែប្រែប្រវត្តិរូប'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: wm.brandForeground,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeroCard(
                      name: user?.name ?? 'Work-Mind User',
                      avatarUrl: profile.avatarUrl,
                      email: email,
                      headline: profile.headline,
                      location: profile.locationLabel,
                      completionPercentage: profile.completionPercentage,
                      completedTasks: completedTasks,
                      totalTasks: totalTasks,
                      streakDays: streakCount,
                      isVerified: user?.onboardingCompleted == true,
                      isKhmer: isKm,
                      onEdit: () => widget.onEditProfile(),
                      onPickPhoto: _openPhotoPicker,
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final tab in [
                            ('all', t('Overview', 'ទូទៅ')),
                            ('personal', t('Personal', 'ផ្ទាល់ខ្លួន')),
                            ('work_study', t('Work & Study', 'ការងារ និងសិក្សា')),
                            ('skills_ai', t('Skills & AI', 'ជំនាញ និង AI')),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _ManageFilterChip(
                                key: ValueKey('manage-filter-${tab.$1}'),
                                label: tab.$2,
                                selected: _selectedTab == tab.$1,
                                onTap: () =>
                                    setState(() => _selectedTab = tab.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (showPersonal) ...[
                      _detailsSectionHeader(
                        t('PERSONAL INFORMATION', 'ព័ត៌មានផ្ទាល់ខ្លួន'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () =>
                            widget.onEditProfile(section: 'personal'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StructuredDetailRow(
                              icon: CupertinoIcons.person_fill,
                              tint: const Color(0xFF5B4DFF),
                              label: t('Full name', 'ឈ្មោះពេញ'),
                              value: user?.name ?? notSet,
                              muted: user?.name == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.mail_solid,
                              tint: const Color(0xFF0EA5E9),
                              label: t('Email address', 'អ៊ីមែលគណនី'),
                              value: email,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.person_crop_rectangle_fill,
                              tint: const Color(0xFF4F46E5),
                              label: t('Headline', 'មុខតំណែង / ចំណងជើង'),
                              value: profile.headline ?? notSet,
                              muted: profile.headline == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.location_solid,
                              tint: const Color(0xFF0EA5E9),
                              label: t('City', 'ទីក្រុង / ខេត្ត'),
                              value: profile.city ?? notSet,
                              muted: profile.city == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.globe,
                              tint: const Color(0xFF0D9488),
                              label: t('Country', 'ប្រទេស'),
                              value: profile.country ?? notSet,
                              muted: profile.country == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.text_quote,
                              tint: const Color(0xFF8B5CF6),
                              label: t('About you', 'អំពីអ្នក'),
                              value: profile.bio ?? notSet,
                              multiline: true,
                              muted: profile.bio == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.square_grid_2x2_fill,
                              tint: const Color(0xFFF59E0B),
                              label: t('Focus areas', 'ផ្នែកប្រវត្តិរូប'),
                              value: sectionLabels.isNotEmpty
                                  ? sectionLabels.join(' · ')
                                  : notSet,
                              muted: sectionLabels.isEmpty,
                            ),
                            const _HairlineDivider(),
                            Row(
                              children: [
                                _IconSquircle(
                                  icon: CupertinoIcons.checkmark_shield_fill,
                                  color: const Color(0xFF10B981),
                                  size: 34,
                                  iconSize: 17,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t('Account status', 'ស្ថានភាពគណនី'),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: wm.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user != null
                                            ? t(
                                                'Member #${user.id} · Active & synced',
                                                'សមាជិក #${user.id} · សកម្ម និង Sync',
                                              )
                                            : t(
                                                'Active & synced',
                                                'សកម្ម និង Sync',
                                              ),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: wm.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  flex: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: wm.successBg,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: wm.successBorder,
                                      ),
                                    ),
                                    child: Text(
                                      user?.onboardingCompleted == true
                                          ? t('Verified', 'បានផ្ទៀងផ្ទាត់')
                                          : t('Pending setup', 'មិនទាន់រៀបចំ'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: wm.successFg,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (showWorkStudy) ...[
                      _detailsSectionHeader(
                        t('WORK & STUDY', 'ការងារ និងការសិក្សា'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () => widget.onEditProfile(section: 'work'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.briefcase_fill,
                              tint: const Color(0xFF4338CA),
                              title: t('Work', 'ការងារ'),
                              badge:
                                  WorkspaceProfileOptions.labelFor(
                                    WorkspaceProfileOptions.workStatuses,
                                    profile.workStatus,
                                    khmer: isKm,
                                  ) ??
                                  notSet,
                              rows: [
                                (
                                  t('Role', 'តួនាទី'),
                                  profile.jobTitle ?? notSet,
                                  profile.jobTitle == null,
                                ),
                                (
                                  t('Company', 'ក្រុមហ៊ុន'),
                                  profile.company ?? notSet,
                                  profile.company == null,
                                ),
                                (
                                  t('Industry', 'វិស័យ'),
                                  profile.industry ?? notSet,
                                  profile.industry == null,
                                ),
                              ],
                            ),
                            const _HairlineDivider(),
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.book_fill,
                              tint: const Color(0xFF0EA5E9),
                              title: t('Study', 'ការសិក្សា'),
                              badge:
                                  WorkspaceProfileOptions.labelFor(
                                    WorkspaceProfileOptions.studyStatuses,
                                    profile.studyStatus,
                                    khmer: isKm,
                                  ) ??
                                  notSet,
                              rows: [
                                (
                                  t('Education', 'កម្រិតសិក្សា'),
                                  WorkspaceProfileOptions.labelFor(
                                        WorkspaceProfileOptions.educationLevels,
                                        profile.educationLevel,
                                        khmer: isKm,
                                      ) ??
                                      profile.educationLevel ??
                                      notSet,
                                  profile.educationLevel == null,
                                ),
                                (
                                  t('Institution', 'សាលា ឬស្ថាប័ន'),
                                  profile.institution ?? notSet,
                                  profile.institution == null,
                                ),
                                (
                                  t('Field of study', 'ជំនាញសិក្សា'),
                                  profile.fieldOfStudy ?? notSet,
                                  profile.fieldOfStudy == null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (showSkillsAi) ...[
                      _detailsSectionHeader(
                        t('SKILLS & NOVA AI', 'ជំនាញ និង NOVA AI'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () => widget.onEditProfile(section: 'skills'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.sparkles,
                              tint: const Color(0xFF7C3AED),
                              title: t(
                                'Nova personalization',
                                'ការកំណត់ Nova AI',
                              ),
                              badge:
                                  aiPreference != null
                                      ? WorkspaceProfileOptions.labelFor(
                                          WorkspaceProfileOptions
                                              .experienceLevels,
                                          aiPreference.experienceLevel,
                                          khmer: isKm,
                                        )
                                      : notSet,
                              rows: [
                                (
                                  t('Main role', 'តួនាទីសំខាន់'),
                                  aiPreference != null
                                      ? (WorkspaceProfileOptions.labelFor(
                                              WorkspaceProfileOptions
                                                  .occupations,
                                              aiPreference.occupation,
                                              khmer: isKm,
                                            ) ??
                                            aiPreference.occupation)
                                      : notSet,
                                  aiPreference == null,
                                ),
                                (
                                  t('Learning', 'ចង់រៀន'),
                                  aiPreference != null &&
                                          aiPreference
                                              .learningInterests
                                              .isNotEmpty
                                      ? aiPreference.learningInterests
                                          .map(
                                            (item) =>
                                                WorkspaceProfileOptions
                                                    .labelFor(
                                                  WorkspaceProfileOptions
                                                      .learningInterests,
                                                  item,
                                                  khmer: isKm,
                                                ) ??
                                                item,
                                          )
                                          .join(', ')
                                      : notSet,
                                  aiPreference == null ||
                                      aiPreference.learningInterests.isEmpty,
                                ),
                                (
                                  t('Help areas', 'ជំនួយ'),
                                  aiPreference != null &&
                                          aiPreference
                                              .assistanceAreas
                                              .isNotEmpty
                                      ? aiPreference.assistanceAreas
                                          .map(
                                            (item) =>
                                                WorkspaceProfileOptions
                                                    .labelFor(
                                                  WorkspaceProfileOptions
                                                      .assistanceAreas,
                                                  item,
                                                  khmer: isKm,
                                                ) ??
                                                item,
                                          )
                                          .join(', ')
                                      : notSet,
                                  aiPreference == null ||
                                      aiPreference.assistanceAreas.isEmpty,
                                ),
                                (
                                  t('Goals / note', 'គោលដៅ / កំណត់ចំណាំ'),
                                  aiPreference?.otherNeeds ?? notSet,
                                  aiPreference?.otherNeeds == null,
                                ),
                              ],
                            ),
                            const _HairlineDivider(),
                            if (profile.skills.isNotEmpty)
                              _TagChipGroup(
                                icon: CupertinoIcons
                                    .chevron_left_slash_chevron_right,
                                tint: wm.infoFg,
                                label: t('Skills', 'ជំនាញ'),
                                tags: profile.skills,
                                bgColor: wm.infoBg,
                                fgColor: wm.infoFg,
                              )
                            else
                              _StructuredDetailRow(
                                icon: CupertinoIcons
                                    .chevron_left_slash_chevron_right,
                                tint: wm.infoFg,
                                label: t('Skills', 'ជំនាញ'),
                                value: notSet,
                                muted: true,
                              ),
                            const _HairlineDivider(),
                            if (profile.interests.isNotEmpty)
                              _TagChipGroup(
                                icon: CupertinoIcons.heart_fill,
                                tint: const Color(0xFFE11D48),
                                label: t('Interests', 'ចំណាប់អារម្មណ៍'),
                                tags: profile.interests,
                                bgColor: wm.violetBg,
                                fgColor: wm.violetFg,
                              )
                            else
                              _StructuredDetailRow(
                                icon: CupertinoIcons.heart_fill,
                                tint: const Color(0xFFE11D48),
                                label: t('Interests', 'ចំណាប់អារម្មណ៍'),
                                value: notSet,
                                muted: true,
                              ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.globe,
                              tint: const Color(0xFF0D9488),
                              label: t(
                                'Website / portfolio',
                                'គេហទំព័រ / Portfolio',
                              ),
                              value: profile.website ?? notSet,
                              muted: profile.website == null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => widget.onOpenSetupStep(0),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: wm.bgElevated,
                        foregroundColor: wm.brandForeground,
                        side: BorderSide(color: wm.brandSoftBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(
                        CupertinoIcons.slider_horizontal_3,
                        size: 18,
                      ),
                      label: Text(
                        t(
                          'Open step-by-step setup wizard',
                          'បើកកម្មវិធីរៀបចំប្រវត្តិរូបតាមជំហាន',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailsSectionHeader(
    String title, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => Builder(
    builder: (context) {
      final wm = context.wm;
      return Padding(
        padding: const EdgeInsets.only(left: 4, right: 2, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: wm.textMuted,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 22, color: context.wm.divider);
}

class _StructuredDetailRow extends StatelessWidget {
  const _StructuredDetailRow({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.multiline = false,
    this.muted = false,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final bool multiline;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        _IconSquircle(icon: icon, color: tint, size: 34, iconSize: 17),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: wm.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
                  height: 1.35,
                  color: muted ? wm.textFaint : wm.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileGroupBlock extends StatelessWidget {
  const _ProfileGroupBlock({
    required this.icon,
    required this.tint,
    required this.title,
    required this.rows,
    this.badge,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String? badge;
  final List<(String, String, bool)> rows;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _IconSquircle(icon: icon, color: tint, size: 34, iconSize: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: wm.textPrimary,
                    ),
                  ),
                  if (badge != null && badge!.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: wm.isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: wm.isDark
                              ? Color.lerp(tint, Colors.white, 0.35)!
                              : tint,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    rows[i].$1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: wm.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: rows[i].$3 ? FontWeight.w500 : FontWeight.w700,
                      color: rows[i].$3 ? wm.textFaint : wm.textPrimary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _TagChipGroup extends StatelessWidget {
  const _TagChipGroup({
    required this.icon,
    required this.tint,
    required this.label,
    required this.tags,
    required this.bgColor,
    required this.fgColor,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final List<String> tags;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _IconSquircle(icon: icon, color: tint, size: 32, iconSize: 16),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: wm.textPrimary,
              ),
            ),
          ],
        ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final tag in tags)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: fgColor.withValues(alpha: 0.18)),
              ),
              child: Text(
                tag,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ),
        ],
      ),
    ],
  );
  }
}

class _IconSquircle extends StatelessWidget {
  const _IconSquircle({
    required this.icon,
    required this.color,
    this.size = 38,
    this.iconSize = 19,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: iconSize, color: color),
  );
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.name,
    required this.email,
    required this.completedTasks,
    required this.totalTasks,
    required this.streakDays,
    required this.isVerified,
    required this.onEdit,
    required this.onPickPhoto,
    this.avatarUrl,
    this.headline,
    this.location,
    this.completionPercentage,
    this.isKhmer = false,
  });

  final String name;
  final String? avatarUrl;
  final String email;
  final String? headline;
  final String? location;
  final int? completionPercentage;
  final int completedTasks;
  final int totalTasks;
  final int streakDays;
  final bool isVerified;
  final bool isKhmer;
  final VoidCallback onEdit;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final hasPhoto = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final pct = (completionPercentage ?? 0).clamp(0, 100);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: wm.cardDecoration(radius: 26, borderWidth: 1.2),
      child: Stack(
        children: [
          // Top Studio Cover Banner + Status pill
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: wm.isDark
                          ? const [
                              Color(0xFF312E81),
                              Color(0xFF4C1D95),
                              Color(0xFF1E1B4B),
                            ]
                          : const [
                              Color(0xFF4F46E5),
                              Color(0xFF6366F1),
                              Color(0xFF7C3AED),
                            ],
                    ),
                  ),
                ),
                Positioned(
                  right: -24,
                  top: -28,
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                Positioned(
                  left: 38,
                  bottom: -36,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isVerified
                              ? CupertinoIcons.checkmark_seal_fill
                              : CupertinoIcons.sparkles,
                          size: 13,
                          color: isVerified
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFFA5F3FC),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isVerified
                              ? (isKhmer ? 'បានផ្ទៀងផ្ទាត់' : 'Synced Workspace')
                              : (isKhmer ? 'កំពុងរៀបចំ' : 'Workspace Setup'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Overlapping avatar & studio identity body
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 52, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    UserAvatar(
                      name: name,
                      avatarUrl: avatarUrl,
                      size: 82,
                      fontSize: 28,
                      borderColor: wm.bgElevated,
                      borderWidth: 3.5,
                      showShadow: true,
                      showCameraBadge: true,
                      onTap: onPickPhoto,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              key: const ValueKey('manage-profile-photo-button'),
                              onPressed: onPickPhoto,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                backgroundColor: wm.bgSubtle,
                                foregroundColor: wm.textPrimary,
                                side: BorderSide(color: wm.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                CupertinoIcons.camera_fill,
                                size: 14,
                                color: wm.brandForeground,
                              ),
                              label: Text(
                                hasPhoto
                                    ? (isKhmer ? 'ប្តូររូបភាព' : 'Change photo')
                                    : (isKhmer ? 'បន្ថែមរូបភាព' : 'Add photo'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: onEdit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                backgroundColor: wm.brand,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(CupertinoIcons.pencil, size: 14),
                              label: Text(
                                isKhmer ? 'កែប្រែប្រវត្តិរូប' : 'Edit profile',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: wm.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
                if (headline != null && headline!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    headline!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.mail,
                          size: 13,
                          color: wm.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: wm.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (location != null && location!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: wm.bgSubtle,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: wm.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: 11,
                              color: wm.infoFg,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                location!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: wm.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3-Column Bento Snapshot Strip
                Row(
                  children: [
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.check_mark_circled_solid,
                        color: wm.successFg,
                        value: '$completedTasks/$totalTasks',
                        label: isKhmer ? 'កិច្ចការសម្រេច' : 'Tasks Done',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.flame_fill,
                        color: wm.warningFg,
                        value: '${streakDays}d',
                        label: isKhmer ? 'ថ្ងៃបន្តបន្ទាប់' : 'Day Streak',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.chart_pie_fill,
                        color: wm.brandForeground,
                        value: '$pct%',
                        label: isKhmer ? 'ភាពពេញលេញ' : 'Completion',
                      ),
                    ),
                  ],
                ),
                if (completionPercentage != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0.05, 1.0),
                      minHeight: 5,
                      backgroundColor: wm.bgMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(wm.brand),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  const _HeroStatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: wm.subtleDecoration(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: wm.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: wm.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageFilterChip extends StatelessWidget {
  const _ManageFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: selected ? wm.brandSoftBg : wm.bgElevated,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? wm.brand : wm.border,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? wm.brandForeground : wm.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: wm.isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: wm.isDark ? 0.35 : 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconSquircle(icon: icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: wm.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: wm.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetDetailRow extends StatelessWidget {
  const _SheetDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: wm.textMuted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: wm.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.previewBg,
    required this.previewCard,
    required this.previewText,
    required this.selected,
    required this.onTap,
    this.splitPreview = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color previewBg;
  final Color previewCard;
  final Color previewText;
  final bool splitPreview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: ValueKey('theme-option-$id'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? wm.brandSoftBg : wm.bgSubtle,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? wm.brandSoftBorder : wm.border,
              width: selected ? 1.6 : 1.1,
            ),
          ),
          child: Row(
            children: [
              // Mini visual preview swatch
              Container(
                width: 48,
                height: 40,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: previewBg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: wm.borderStrong, width: 1),
                ),
                child: splitPreview
                    ? Row(
                        children: [
                          Expanded(
                            child: Container(
                              color: const Color(0xFFF3F5FA),
                              alignment: Alignment.center,
                              child: const Icon(
                                CupertinoIcons.sun_max_fill,
                                size: 12,
                                color: Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              color: const Color(0xFF080C16),
                              alignment: Alignment.center,
                              child: const Icon(
                                CupertinoIcons.moon_fill,
                                size: 12,
                                color: Color(0xFFA5B4FC),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Stack(
                        children: [
                          Positioned(
                            left: 6,
                            right: 6,
                            top: 8,
                            bottom: 6,
                            child: Container(
                              decoration: BoxDecoration(
                                color: previewCard,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 4,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    height: 4,
                                    width: 18,
                                    decoration: BoxDecoration(
                                      color: previewText,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Container(
                                    height: 3,
                                    width: 12,
                                    decoration: BoxDecoration(
                                      color: previewText.withValues(alpha: 0.4),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          icon,
                          size: 14,
                          color: selected ? wm.brandForeground : wm.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? wm.brandForeground
                                  : wm.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: wm.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? CupertinoIcons.checkmark_alt_circle_fill
                    : CupertinoIcons.circle,
                size: 20,
                color: selected ? wm.brandForeground : wm.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
