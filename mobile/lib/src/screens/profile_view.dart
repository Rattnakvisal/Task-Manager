import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../widgets/sweet_alert.dart';
import 'onboarding_screen.dart';
import 'workspace_onboarding_screen.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.state,
    required this.onOpenFocus,
  });

  final AppState state;
  final VoidCallback onOpenFocus;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _signingOut = false;

  AppState get state => widget.state;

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

  Future<void> _editProfile() async {
    final saved = await showWorkMindModalCard<bool>(
      context,
      barrierLabel: 'Edit profile',
      builder: (_) => _AccountEditor(state: state),
    );
    if (saved == true && mounted) {
      await SweetAlert.success(
        context,
        title: 'Profile Updated!',
        message: 'Your display name has been updated across your account.',
      );
    }
  }

  Future<void> _openWorkspaceSetup() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            WorkspaceOnboardingScreen(state: state, allowDismiss: true),
      ),
    );
    if (saved == true && mounted) {
      await SweetAlert.success(
        context,
        title: 'Workspace Profile Saved!',
        message:
            'Your personal, work, study, and Nova AI preferences are now synced.',
      );
    }
  }

  Future<void> _showDataSession() => showWorkMindModalCard<void>(
    context,
    barrierLabel: 'Data & Session',
    builder: (ctx) => WorkMindModalCard(
      badgeLabel: 'PRIVACY & SESSION',
      title: 'Data & Session',
      subtitle: 'Your active account and encrypted session details.',
      icon: CupertinoIcons.lock_shield_fill,
      palette: WorkMindModalPalette.success,
      maxWidth: 380,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _InfoBanner(
            icon: CupertinoIcons.lock_shield_fill,
            color: Color(0xFF10B981),
            title: 'Encrypted Session Storage',
            subtitle:
                'Your access token is stored securely using Keychain / Keystore and sent only over authenticated requests.',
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
                  label: 'Account Holder',
                  value: state.user?.name ?? 'User',
                ),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                _SheetDetailRow(
                  label: 'Email',
                  value: state.user?.email ?? 'Not signed in',
                ),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                _SheetDetailRow(
                  label: 'Account ID',
                  value: state.user != null ? '#${state.user!.id}' : '—',
                ),
              ],
            ),
          ),
        ],
      ),
      footer: WorkMindGradientButton(
        label: 'Got It',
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
    message:
        'Stay organized with structured tasks, daily focus timers, and streak tracking across your account.',
    confirmText: 'Got It',
  );

  Future<void> _logout() async {
    if (_signingOut) return;
    final confirmed = await showWorkMindConfirmDialog(
      context,
      badgeLabel: 'SIGN OUT',
      title: 'Sign Out?',
      message:
          'You will need to sign back in to access your tasks and account.',
      icon: CupertinoIcons.square_arrow_right,
      palette: WorkMindModalPalette.rose,
      confirmText: 'Sign Out',
      cancelText: 'Cancel',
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
          const SnackBar(
            content: Text('Could not sign out right now. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final profile = user?.profile ?? const UserProfileData();
    final aiPreference = user?.aiPreference;
    final initials = _initials(user?.name);
    final email = user?.email ?? 'No email available';
    final workHeadline = [
      profile.jobTitle,
      profile.company,
    ].whereType<String>().join(' @ ');
    final studySummary = [
      WorkspaceProfileOptions.labelFor(
        WorkspaceProfileOptions.educationLevels,
        profile.educationLevel,
      ),
      profile.institution,
      profile.fieldOfStudy,
    ].whereType<String>().where((item) => item.isNotEmpty).join(' · ');

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'SETTINGS & ACCOUNT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: Color(0xFF707082),
            ),
          ),
          const SizedBox(height: 14),
          _ProfileHeroCard(
            initials: initials,
            name: user?.name ?? 'Work-Mind User',
            email: email,
            headline: profile.headline,
            location: profile.locationLabel,
            completionPercentage: profile.hasExtendedDetails
                ? profile.completionPercentage
                : null,
            onEdit: _editProfile,
          ),
          const SizedBox(height: 22),
          _section('PERSONAL INFORMATION', [
            _infoTile(
              CupertinoIcons.mail_solid,
              const Color(0xFF0EA5E9),
              'Email address',
              email,
            ),
            if (profile.headline != null)
              _infoTile(
                CupertinoIcons.person_crop_rectangle_fill,
                const Color(0xFF4F46E5),
                'Headline',
                profile.headline!,
              ),
            if (profile.locationLabel != null)
              _infoTile(
                CupertinoIcons.location_solid,
                const Color(0xFF0EA5E9),
                'Location',
                profile.locationLabel!,
              ),
            if (profile.bio != null)
              _infoTile(
                CupertinoIcons.text_quote,
                const Color(0xFF8B5CF6),
                'About you',
                profile.bio!,
              ),
            _infoTile(
              CupertinoIcons.number_circle_fill,
              const Color(0xFF5B4DFF),
              'Account ID',
              user != null ? 'Member #${user.id}' : 'Member',
            ),
            _infoTile(
              CupertinoIcons.checkmark_shield_fill,
              const Color(0xFF10B981),
              'Account status',
              'Active & synced',
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Verified',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
            ),
          ]),
          if (profile.hasWorkInfo || profile.hasStudyInfo) ...[
            const SizedBox(height: 18),
            _section('WORK & STUDY', [
              if (profile.hasWorkInfo)
                _infoTile(
                  CupertinoIcons.briefcase_fill,
                  const Color(0xFF4338CA),
                  WorkspaceProfileOptions.labelFor(
                        WorkspaceProfileOptions.workStatuses,
                        profile.workStatus,
                      ) ??
                      'Work',
                  workHeadline.isNotEmpty
                      ? [
                          workHeadline,
                          if (profile.industry != null) profile.industry!,
                        ].join(' · ')
                      : (profile.industry ?? 'Work details saved'),
                ),
              if (profile.hasStudyInfo)
                _infoTile(
                  CupertinoIcons.book_fill,
                  const Color(0xFF0EA5E9),
                  WorkspaceProfileOptions.labelFor(
                        WorkspaceProfileOptions.studyStatuses,
                        profile.studyStatus,
                      ) ??
                      'Study',
                  studySummary.isNotEmpty
                      ? studySummary
                      : 'Study details saved',
                ),
            ]),
          ],
          if (profile.hasSkillsOrInterests || aiPreference != null) ...[
            const SizedBox(height: 18),
            _section('SKILLS & NOVA AI', [
              if (aiPreference != null)
                _infoTile(
                  CupertinoIcons.sparkles,
                  const Color(0xFF7C3AED),
                  'Nova personalization',
                  '${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.occupations, aiPreference.occupation) ?? aiPreference.occupation} · ${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.experienceLevels, aiPreference.experienceLevel) ?? aiPreference.experienceLevel}',
                ),
              if (profile.skills.isNotEmpty)
                _infoTile(
                  CupertinoIcons.chevron_left_slash_chevron_right,
                  const Color(0xFF2563EB),
                  'Skills',
                  profile.skills.join(', '),
                ),
              if (profile.interests.isNotEmpty)
                _infoTile(
                  CupertinoIcons.heart_fill,
                  const Color(0xFFE11D48),
                  'Interests',
                  profile.interests.join(', '),
                ),
              if (profile.website != null)
                _infoTile(
                  CupertinoIcons.globe,
                  const Color(0xFF0D9488),
                  'Website / portfolio',
                  profile.website!,
                ),
            ]),
          ],
          const SizedBox(height: 18),
          _section('ACCOUNT & SUPPORT', [
            _tile(
              CupertinoIcons.person_crop_circle_fill,
              const Color(0xFF7C3AED),
              'Account details',
              'Update your display name & profile',
              _editProfile,
            ),
            _tile(
              CupertinoIcons.person_badge_plus_fill,
              const Color(0xFF4F46E5),
              'Workspace & profile setup',
              'Edit bio, work, study, skills & Nova AI',
              _openWorkspaceSetup,
            ),
            _tile(
              CupertinoIcons.lock_shield_fill,
              const Color(0xFF10B981),
              'Data & session',
              'Privacy and active session details',
              _showDataSession,
            ),
            _tile(
              CupertinoIcons.sparkles,
              const Color(0xFF3B82F6),
              'App tour',
              'Replay the welcome overview',
              _replayTour,
            ),
            _tile(
              CupertinoIcons.info_circle_fill,
              const Color(0xFFF59E0B),
              'About Work-Mind',
              'App information & version',
              _showAbout,
            ),
          ]),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: _signingOut ? null : _logout,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              foregroundColor: const Color(0xFFE11D48),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFFECDD3)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(CupertinoIcons.square_arrow_right, size: 19),
            label: Text(
              _signingOut ? 'Signing out…' : 'Sign Out',
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              'Work-Mind · Personal Account',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> tiles) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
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
      Card(
        child: Column(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  indent: 62,
                  endIndent: 16,
                  color: Color(0xFFF1F5F9),
                ),
              tiles[i],
            ],
          ],
        ),
      ),
    ],
  );

  Widget _tile(
    IconData icon,
    Color tint,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    leading: _IconSquircle(icon: icon, color: tint),
    title: Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: Color(0xFF0F172A),
      ),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
    ),
    trailing: const Icon(
      CupertinoIcons.chevron_right,
      size: 16,
      color: Color(0xFF94A3B8),
    ),
    onTap: onTap,
  );

  Widget _infoTile(
    IconData icon,
    Color tint,
    String label,
    String value, {
    Widget? trailing,
    VoidCallback? onTap,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    leading: _IconSquircle(icon: icon, color: tint),
    title: Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF64748B),
      ),
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    ),
    trailing: trailing,
    onTap: onTap,
  );
}

class _IconSquircle extends StatelessWidget {
  const _IconSquircle({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: 19, color: color),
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
    required this.onEdit,
  });

  final String initials;
  final String name;
  final String email;
  final String? headline;
  final String? location;
  final int? completionPercentage;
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
              const SizedBox(height: 18),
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
                            location ?? 'Personal Account',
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
                        'Profile $completionPercentage%',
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
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.pencil, size: 16),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Edit profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w700),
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

class _AccountEditor extends StatefulWidget {
  const _AccountEditor({required this.state});
  final AppState state;

  @override
  State<_AccountEditor> createState() => _AccountEditorState();
}

class _AccountEditorState extends State<_AccountEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.state.user?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _previewInitials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.state.updateProfileName(_name.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not update your profile. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.state.user?.email ?? '';

    return PopScope(
      canPop: !_busy,
      child: WorkMindModalCard(
        badgeLabel: 'ACCOUNT PROFILE',
        title: 'Edit profile',
        subtitle: 'Update your display name across Work-Mind.',
        icon: CupertinoIcons.person_crop_circle_fill,
        palette: WorkMindModalPalette.brand,
        maxWidth: 400,
        body: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _name,
                builder: (context, value, _) {
                  final trimmed = value.text.trim();
                  final previewName = trimmed.isEmpty
                      ? (widget.state.user?.name ?? 'Your Name')
                      : trimmed;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF5F3FF), Color(0xFFEEF2FF)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE0E7FF)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF5B4DFF),
                                Color(0xFF7C3AED),
                              ],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF5B4DFF).withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            _previewInitials(previewName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                previewName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'FULL NAME',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                enabled: !_busy,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.name],
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your full name',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  prefixIcon: const Icon(
                    CupertinoIcons.person_fill,
                    size: 18,
                    color: Color(0xFF5B4DFF),
                  ),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _name,
                    builder: (context, value, _) {
                      if (_busy || value.text.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return IconButton(
                        onPressed: _name.clear,
                        icon: const Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 18,
                          color: Color(0xFF94A3B8),
                        ),
                      );
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFF5B4DFF),
                      width: 1.8,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter your name.'
                    : null,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 10),
              const Text(
                'SIGN-IN EMAIL',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.mail_solid,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SelectableText(
                        email,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.lock_fill,
                            size: 11,
                            color: Color(0xFF475569),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Locked',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          size: 18,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFFB91C1C),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        footer: Row(
          children: [
            Expanded(
              child: WorkMindSecondaryButton(
                label: 'Cancel',
                onTap: _busy ? null : () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: WorkMindGradientButton(
                label: _busy ? 'Saving…' : 'Save changes',
                palette: WorkMindModalPalette.brand,
                busy: _busy,
                onTap: _busy ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
