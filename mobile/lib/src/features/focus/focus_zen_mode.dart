part of 'focus_view.dart';

extension _FocusZenMode on _FocusViewState {
  Widget _buildZenMode() {
    final displaySeconds = _isFlowMode ? _flowSeconds : _remainingSeconds;
    final minutes = (displaySeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (displaySeconds % 60).toString().padLeft(2, '0');
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(minHeight: math.max(480, screenHeight - 140)),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.spa_rounded, color: Colors.white70, size: 14),
                    SizedBox(width: 6),
                    Text(
                      'ZEN FOCUS MODE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.fullscreen_exit_rounded,
                  color: Colors.white70,
                ),
                tooltip: 'Exit Zen Mode',
                onPressed: () => _updateView(() => _isZenMode = false),
              ),
            ],
          ),
          const SizedBox(height: 36),
          Column(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) => Text(
                  '$minutes:$seconds',
                  style: TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    shadows: _isRunning
                        ? [
                            Shadow(
                              color: _currentModeColor.withValues(
                                alpha: _pulseController.value * 0.7,
                              ),
                              blurRadius: 30,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _modeTitle.toUpperCase(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Colors.white60),
                onPressed: _resetTimer,
              ),
              const SizedBox(width: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _currentModeColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 36,
                    vertical: 18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: _isRunning ? _pauseTimer : _startTimer,
                icon: Icon(
                  _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(
                  _isRunning ? 'Pause' : 'Resume',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              IconButton(
                icon: const Icon(
                  Icons.skip_next_rounded,
                  color: Colors.white60,
                ),
                onPressed: () => _session.finishSessionEarly(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
