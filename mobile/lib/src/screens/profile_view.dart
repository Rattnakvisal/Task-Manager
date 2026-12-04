import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/workspace_page_header.dart';
import 'edit_profile_page.dart';
import 'notifications_page.dart';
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

  String _initials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _SheetDetailRow(
                  label: _t('Account Holder', 'ម្ចាស់គណនី'),
                  value: state.user?.name ?? _t('User', 'អ្នកប្រើប្រាស់'),
                ),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                _SheetDetailRow(
                  label: _t('Email', 'អ៊ីមែល'),
                  value: state.user?.email ?? _t('Not signed in', 'មិនទាន់ចូល'),
                ),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                _SheetDetailRow(
                  label: _t('Account ID', 'លេខសម្គាល់គណនី'),
                  value: state.user != null ? '#${state.user!.id}' : '—',
                ),
              ],
            ),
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
        final initials = _initials(user?.name);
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
              initials: initials,
              name: user?.name ?? 'Work-Mind User',
              email: email,
              onTap: _openManageProfile,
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
              ],
            ),
            const SizedBox(height: 18),
            _MinimalMenuGroup(
              title: _t('Preferences', 'ចំណូលចិត្ត'),
              items: [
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
                foregroundColor: const Color(0xFFE11D48),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFFEE2E2)),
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
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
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
    required this.initials,
    required this.name,
    required this.email,
    required this.onTap,
  });

  final String initials;
  final String name;
  final String email;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0F2F8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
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
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEEF2FF),
                    border: Border.all(
                      color: const Color(0xFFE0E7FF),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF4F46E5),
                    ),
                  ),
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
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF64748B),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF0F2F8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: Color(0xFFF1F5F9),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: data.rowKey,
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14.5),
          child: Row(
            children: [
              Icon(data.icon, size: 20, color: const Color(0xFF1E293B)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF111827),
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
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              const Icon(
                CupertinoIcons.arrow_right,
                size: 15,
                color: Color(0xFF475569),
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
/// completely without cluttering the main Profile menu.
class ProfileDetailsScreen extends StatelessWidget {
  const ProfileDetailsScreen({
    super.key,
    required this.state,
    required this.onEditProfile,
    required this.onOpenSetupStep,
  });

  final AppState state;
  final Future<void> Function({String? section}) onEditProfile;
  final Future<void> Function(int step) onOpenSetupStep;

  String _initials(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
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
        final initials = _initials(user?.name);
        final email = user?.email ?? t('No email available', 'មិនមានអ៊ីមែល');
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

        return Scaffold(
          backgroundColor: surfaceBg,
          appBar: AppBar(
            backgroundColor: surfaceBg,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: const BackButton(key: ValueKey('manage-profile-back')),
            title: Text(
              t('Manage Profile', 'គ្រប់គ្រងប្រវត្តិរូប'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => onEditProfile(),
                child: Text(
                  t('Edit profile', 'កែប្រែប្រវត្តិរូប'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: brandPurple,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeroCard(
                      initials: initials,
                      name: user?.name ?? 'Work-Mind User',
                      email: email,
                      headline: profile.headline,
                      location: profile.locationLabel,
                      completionPercentage: profile.completionPercentage,
                      isKhmer: isKm,
                      onEdit: () => onEditProfile(),
                    ),
                    const SizedBox(height: 20),
                    _detailsSectionHeader(
                      t('PERSONAL INFORMATION', 'ព័ត៌មានផ្ទាល់ខ្លួន'),
                      actionLabel: t('Edit', 'កែប្រែ'),
                      onAction: () => onEditProfile(section: 'personal'),
                    ),
                    Card(
                      child: Padding(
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
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user != null
                                            ? t(
                                                'Member #${user.id} · Active & synced',
                                                'សមាជិក #${user.id} · សកម្ម និង Sync',
                                              )
                                            : t('Active & synced', 'សកម្ម និង Sync'),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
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
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      user?.onboardingCompleted == true
                                          ? t('Verified', 'បានផ្ទៀងផ្ទាត់')
                                          : t('Pending setup', 'មិនទាន់រៀបចំ'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF059669),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _detailsSectionHeader(
                      t('WORK & STUDY', 'ការងារ និងការសិក្សា'),
                      actionLabel: t('Edit', 'កែប្រែ'),
                      onAction: () => onEditProfile(section: 'work'),
                    ),
                    Card(
                      child: Padding(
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
                    ),
                    const SizedBox(height: 18),
                    _detailsSectionHeader(
                      t('SKILLS & NOVA AI', 'ជំនាញ និង NOVA AI'),
                      actionLabel: t('Edit', 'កែប្រែ'),
                      onAction: () => onEditProfile(section: 'skills'),
                    ),
                    Card(
                      child: Padding(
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
                                tint: const Color(0xFF2563EB),
                                label: t('Skills', 'ជំនាញ'),
                                tags: profile.skills,
                                bgColor: const Color(0xFFEFF6FF),
                                fgColor: const Color(0xFF1D4ED8),
                              )
                            else
                              _StructuredDetailRow(
                                icon: CupertinoIcons
                                    .chevron_left_slash_chevron_right,
                                tint: const Color(0xFF2563EB),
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
                                bgColor: const Color(0xFFF5F3FF),
                                fgColor: const Color(0xFF6D28D9),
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
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => onOpenSetupStep(0),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: Colors.white,
                        foregroundColor: brandPurple,
                        side: const BorderSide(color: Color(0xFFE0E7FF)),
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
  }) => Padding(
    padding: const EdgeInsets.only(left: 4, right: 2, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4F46E5),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 22, color: Color(0xFFF1F5F9));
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
  Widget build(BuildContext context) => Row(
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
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
                height: 1.35,
                color: muted
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    ],
  );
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
  Widget build(BuildContext context) => Column(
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
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                if (badge != null && badge!.trim().isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: tint,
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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  rows[i].$2,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: rows[i].$3 ? FontWeight.w500 : FontWeight.w700,
                    color: rows[i].$3
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF0F172A),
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _IconSquircle(icon: icon, color: tint, size: 32, iconSize: 16),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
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
    required this.initials,
    required this.name,
    required this.email,
    this.headline,
    this.location,
    this.completionPercentage,
    this.isKhmer = false,
    required this.onEdit,
  });

  final String initials;
  final String name;
  final String email;
  final String? headline;
  final String? location;
  final int? completionPercentage;
  final bool isKhmer;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF5B4DFF), Color(0xFF6D28D9)],
      ),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF5B4DFF).withValues(alpha: 0.28),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -34,
          top: -34,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        Positioned(
          left: -28,
          bottom: -44,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                            width: 3,
                          ),
                        ),
                        child: Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5B4DFF),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.35,
                          ),
                        ),
                        if (headline != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            headline!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFA5F3FC),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (completionPercentage != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (completionPercentage! / 100).clamp(0.05, 1.0),
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF67E8F9),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          location != null
                              ? CupertinoIcons.location_solid
                              : CupertinoIcons.checkmark_seal_fill,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            location ??
                                (isKhmer ? 'គណនីផ្ទាល់ខ្លួន' : 'Personal Account'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (completionPercentage != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isKhmer
                            ? 'ប្រវត្តិរូប $completionPercentage%'
                            : 'Profile $completionPercentage%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  FilledButton.tonal(
                    onPressed: onEdit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF4338CA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.pencil, size: 16),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isKhmer ? 'កែប្រែប្រវត្តិរូប' : 'Edit profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: 0.2)),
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
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SheetDetailRow extends StatelessWidget {
  const _SheetDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
    ],
  );
}
