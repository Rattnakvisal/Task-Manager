part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupFooter on _WorkspaceOnboardingScreenState {
  Widget _buildFooter() {
    final wm = context.wm;
    return Container(
      decoration: BoxDecoration(
        color: wm.bgElevated,
        border: Border(top: BorderSide(color: wm.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 5,
                      backgroundColor: wm.bgMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(wm.brand),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => _goToStep(_step - 1),
                          child: Text(_t('Back', 'ថយក្រោយ')),
                        ),
                      const Spacer(),
                      Text(
                        '${_step + 1} / 3',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: wm.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: FilledButton(
                          key: ValueKey(
                            _step < 2
                                ? 'onboarding-continue-button'
                                : 'onboarding-finish-button',
                          ),
                          onPressed: _saving
                              ? null
                              : _step < 2
                              ? () => _goToStep(_step + 1)
                              : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _step < 2
                                      ? _t('Continue →', 'បន្ត →')
                                      : widget.allowDismiss
                                      ? _t(
                                          'Save profile ✨',
                                          'រក្សាទុកប្រវត្តិរូប ✨',
                                        )
                                      : _t(
                                          'Finish setup ✨',
                                          'បញ្ចប់ការរៀបចំ ✨',
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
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
        ),
      ),
    );
  }
}
