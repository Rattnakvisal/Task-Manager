part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupHeader on _WorkspaceOnboardingScreenState {
  Widget _buildHeroHeader({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
    required int completionPct,
  }) {
    final steps = [
      (
        _t('About you', 'អំពីអ្នក'),
        _t('Profile details', 'ព័ត៌មានផ្ទាល់ខ្លួន'),
      ),
      (
        _t('Your world', 'ពិភពរបស់អ្នក'),
        _t('Work & study', 'ការងារ និងការសិក្សា'),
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
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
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
                  Semantics(
                    button: true,
                    label: _t('Switch language', 'ប្តូរភាសា'),
                    child: InkWell(
                      key: const ValueKey('onboarding-language-toggle'),
                      onTap: _saving ? null : widget.state.toggleLanguage,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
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
                              size: 13.5,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isKm ? 'ខ្មែរ' : 'EN',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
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
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      icon: const Icon(CupertinoIcons.xmark, size: 14),
                      label: Text(_t('Close', 'បិទ')),
                    )
                  else
                    TextButton(
                      onPressed: _signingOut ? null : _signOut,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withValues(alpha: 0.9),
                      ),
                      child: Text(
                        _signingOut
                            ? _t('Signing out…', 'កំពុងចាកចេញ…')
                            : _t('Sign out', 'ចាកចេញ'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _t(
                  'Let’s make WorkMind yours',
                  'តោះរៀបចំ WorkMind ឱ្យសមនឹងអ្នក',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  'Welcome, $displayName. Keep your personal, work, study, and Nova context clear across web and mobile.',
                  'សូមស្វាគមន៍ $displayName។ បំពេញព័ត៌មានផ្ទាល់ខ្លួន ការងារ ការសិក្សា និង Nova ដើម្បីប្រើប្រាស់រួមគ្នាលើ Web និង Mobile។',
                ),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          name: displayName,
                          avatarUrl: widget.state.user?.profile.avatarUrl,
                          size: 42,
                          fontSize: 14,
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF4338CA),
                          borderWidth: 0,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              if (displayEmail.isNotEmpty)
                                Text(
                                  displayEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11.5,
                                  ),
                                ),
                              if (headlinePreview.isNotEmpty ||
                                  locationPreview.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    [
                                      if (headlinePreview.isNotEmpty)
                                        headlinePreview,
                                      if (locationPreview.isNotEmpty)
                                        locationPreview,
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFA5F3FC),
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
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$completionPct%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (completionPct / 100).clamp(0.05, 1.0),
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF67E8F9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: i <= _step + 1 ? () => _goToStep(i) : null,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: i == _step
                                ? Colors.white
                                : Colors.white.withValues(
                                    alpha: i < _step ? 0.2 : 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < _step
                                      ? const Color(0xFF10B981)
                                      : i == _step
                                      ? const Color(0xFF4338CA)
                                      : Colors.white.withValues(alpha: 0.24),
                                ),
                                child: Text(
                                  i < _step ? '✓' : '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      steps[i].$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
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
                                        fontSize: 9.5,
                                        color: i == _step
                                            ? const Color(0xFF64748B)
                                            : Colors.white.withValues(
                                                alpha: 0.72,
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
    );
  }
}
