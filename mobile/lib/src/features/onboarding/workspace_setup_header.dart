part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupHeader on _WorkspaceOnboardingScreenState {
  Widget _buildStickyTopHeader({required int completionPct}) {
    final steps = [
      (
        _t('About you', 'អំពីអ្នក'),
        _t('Profile', 'ប្រវត្តិរូប'),
      ),
      (
        _t('Your world', 'ពិភពអ្នក'),
        _t('Work & study', 'ការងារ-សិក្សា'),
      ),
      (_t('Meet Nova', 'ស្គាល់ Nova'), _t('AI setup', 'កំណត់ AI')),
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D4ED8), Color(0xFF4338CA), Color(0xFF6D28D9)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.checkmark_seal_fill,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _t('WorkMind Setup', 'ការរៀបចំ WorkMind'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (_step > 0 && MediaQuery.sizeOf(context).width >= 360) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$completionPct%',
                            style: const TextStyle(
                              color: Color(0xFFA5F3FC),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Semantics(
                        button: true,
                        label: _t('Switch language', 'ប្តូរភាសា'),
                        child: InkWell(
                          key: const ValueKey('onboarding-language-toggle'),
                          onTap: _saving ? null : widget.state.toggleLanguage,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  CupertinoIcons.globe,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isKm ? 'ខ្មែរ' : 'EN',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (widget.allowDismiss)
                        IconButton(
                          tooltip: _t('Close', 'បិទ'),
                          onPressed: () => Navigator.of(context).pop(false),
                          style: IconButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.14,
                            ),
                            minimumSize: const Size(34, 34),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(CupertinoIcons.xmark, size: 15),
                        )
                      else
                        TextButton(
                          onPressed: _signingOut ? null : _signOut,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white.withValues(
                              alpha: 0.92,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _signingOut
                                ? _t('Signing out…', 'កំពុងចាកចេញ…')
                                : _t('Sign out', 'ចាកចេញ'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < steps.length; i++) ...[
                        if (i > 0) const SizedBox(width: 7),
                        Expanded(
                          child: InkWell(
                            onTap: i <= _step + 1 ? () => _goToStep(i) : null,
                            borderRadius: BorderRadius.circular(13),
                            child: AnimatedContainer(
                              duration: motionDuration(context, 220),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: i == _step
                                    ? Colors.white
                                    : Colors.white.withValues(
                                        alpha: i < _step ? 0.20 : 0.11,
                                      ),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 21,
                                    height: 21,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i < _step
                                          ? const Color(0xFF10B981)
                                          : i == _step
                                          ? const Color(0xFF4338CA)
                                          : Colors.white.withValues(
                                              alpha: 0.24,
                                            ),
                                    ),
                                    child: Text(
                                      i < _step ? '✓' : '${i + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          steps[i].$1,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: i == _step
                                                ? const Color(0xFF1E1B4B)
                                                : Colors.white,
                                          ),
                                        ),
                                        Text(
                                          steps[i].$2,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: i == _step
                                                ? const Color(0xFF64748B)
                                                : Colors.white.withValues(
                                                    alpha: 0.76,
                                                  ),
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
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityHeroBanner({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
    required int completionPct,
  }) {
    final wm = context.wm;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: wm.isDark
              ? const [Color(0xFF1E1B4B), Color(0xFF312E81)]
              : const [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: wm.isDark ? const Color(0xFF4338CA) : const Color(0xFFC7D2FE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(
              'Let’s make WorkMind yours',
              'តោះរៀបចំ WorkMind ឱ្យសមនឹងអ្នក',
            ),
            style: TextStyle(
              color: wm.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _t(
              'Welcome, $displayName. Set up your personal, work, study, and Nova context in under a minute.',
              'សូមស្វាគមន៍ $displayName។ រៀបចំព័ត៌មានផ្ទាល់ខ្លួន ការងារ ការសិក្សា និង Nova ក្នុងពេលតិចជាង ១ នាទី។',
            ),
            style: TextStyle(
              color: wm.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: wm.bgElevated.withValues(alpha: wm.isDark ? 0.72 : 0.92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: wm.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    UserAvatar(
                      name: displayName,
                      avatarUrl: widget.state.user?.profile.avatarUrl,
                      size: 40,
                      fontSize: 14,
                      backgroundColor: wm.brand,
                      foregroundColor: Colors.white,
                      borderWidth: 0,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: wm.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          if (displayEmail.isNotEmpty)
                            Text(
                              displayEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: wm.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          if (headlinePreview.isNotEmpty ||
                              locationPreview.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                [
                                  if (headlinePreview.isNotEmpty)
                                    headlinePreview,
                                  if (locationPreview.isNotEmpty)
                                    locationPreview,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: wm.brandForeground,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: wm.brandSoftBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$completionPct%',
                        style: TextStyle(
                          color: wm.brandForeground,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (completionPct / 100).clamp(0.05, 1.0),
                    minHeight: 4.5,
                    backgroundColor: wm.bgMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(wm.brand),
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
