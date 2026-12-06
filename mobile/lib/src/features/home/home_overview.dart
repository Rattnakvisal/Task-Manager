part of 'home_shell.dart';

extension _HomeOverview on _HomeShellState {
  List<Widget> _homeLoading() => [
    SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          WorkspacePageHeader(
            eyebrow: 'WORKSPACE',
            title: 'Home',
            subtitle: state.startupError != null || _error != null
                ? 'Your workspace will appear when reconnected.'
                : 'Loading your tasks and schedule…',
          ),
          const SizedBox(height: 20),
          if (state.starting || state.busy)
            const HomeBodySkeleton()
          else
            const EmptyTasks(
              title: 'Let’s reconnect',
              message: 'Pull down or tap Retry to load your workspace.',
            ),
        ],
      ),
    ),
  ];

  List<Widget> _home() {
    final total = state.tasks.length;
    final completed = state.tasks.where((t) => t.completed).length;
    final inProgressCount = state.tasks
        .where((t) => t.status == 'in_progress')
        .length;
    final pendingCount = state.tasks.where((t) => t.status == 'pending').length;
    final progressRatio = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;

    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            // 1. Header: Avatar + "Hello, Chun 👋" + "Plan · Organize · Get Things Done" + Bell
            StaggeredSectionEntrance(
              index: 0,
              child: WorkspaceHomeHeader(
                state: state,
                bellKey: const ValueKey('home-notification-bell'),
                onOpenNova: () => showNovaAiSheet(
                  context,
                  state: state,
                  onOpenTask: _viewDetail,
                ),
                onOpenNotifications: _showReminders,
              ),
            ),
            const SizedBox(height: 14),

            if (state.busy)
              const HomeBodySkeleton()
            else ...[
              // 1.5 Quick Action & Focus Pulse Dock
              StaggeredSectionEntrance(
                index: 0,
                child: _buildQuickActionDock(state.tasks),
              ),
              const SizedBox(height: 14),

              // 2. Hero Slideshow / Carousel (Interactive, Auto-playing & Swipeable)
              StaggeredSectionEntrance(
                index: 1,
                child: HomeHeroSlideshow(
                  total: total,
                  completed: completed,
                  streak: state.streak,
                  onOpenTasks: () => _selectTab(1),
                  onOpenFocus: () => _selectTab(3),
                  onOpenStreak: () =>
                      showStreakCelebrationSheet(context, state.streak),
                ),
              ),
              const SizedBox(height: 14),

              // 2.5 Nova AI & Daily Standup Card (Synced with Web)
              StaggeredSectionEntrance(
                index: 1,
                child: _buildNovaAssistantCard(),
              ),
              const SizedBox(height: 16),

              // 3. "Today's Plan" Timeline Card with connecting line & status badges
              StaggeredSectionEntrance(
                index: 2,
                child: _buildTodaysPlanCard(state.tasks),
              ),
              const SizedBox(height: 16),

              // 4. Middle Row: "My Progress" (Donut Chart) + "Streak" (Live Animated Daily Streak)
              StaggeredSectionEntrance(
                index: 3,
                child: _buildMockupProgressAndStreakRow(
                  total: total,
                  completed: completed,
                  inProgress: inProgressCount,
                  pending: pendingCount,
                  progressRatio: progressRatio,
                  streak: state.streak,
                ),
              ),
              const SizedBox(height: 16),

              // 6. "Upcoming Tasks" Card with bullet dots & category tags
              StaggeredSectionEntrance(
                index: 4,
                child: _buildUpcomingTasksCard(state.tasks),
              ),
            ],
            const SizedBox(height: 28),
          ],
        ),
      ),
    ];
  }

  Widget _buildQuickActionDock(List<Task> tasks) {
    final wm = context.wm;
    final isKm = state.isKhmer;
    final today = dateOnly(DateTime.now());
    final dueTodayCount = tasks
        .where((t) => !t.completed && t.dueDate == today)
        .length;
    final highPriorityCount = tasks
        .where((t) => !t.completed && t.priority == 'high')
        .length;
    final inProgressCount = tasks
        .where((t) => t.status == 'in_progress')
        .length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _QuickDockChip(
            icon: CupertinoIcons.add_circled_solid,
            label: wmText(isKm, 'New Task', 'បន្ថែមកិច្ចការ'),
            fg: Colors.white,
            bg: wm.brand,
            border: wm.brand,
            onTap: () => _edit(),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.flame_fill,
            label: wmText(isKm, 'High Priority', 'អាទិភាពខ្ពស់'),
            badge: highPriorityCount > 0 ? '$highPriorityCount' : null,
            fg: wm.dangerFg,
            bg: wm.dangerBg,
            border: wm.dangerBorder,
            onTap: () => _openTasksFiltered(priority: 'high'),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.bolt_fill,
            label: wmText(isKm, 'In Progress', 'កំពុងធ្វើ'),
            badge: inProgressCount > 0 ? '$inProgressCount' : null,
            fg: wm.violetFg,
            bg: wm.violetBg,
            border: wm.violetBorder,
            onTap: () => _openTasksFiltered(status: 'in_progress'),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.calendar_today,
            label: wmText(isKm, 'Today', 'ថ្ងៃនេះ'),
            badge: dueTodayCount > 0 ? '$dueTodayCount' : null,
            fg: wm.brandForeground,
            bg: wm.brandSoftBg,
            border: wm.brandSoftBorder,
            onTap: () => _openCalendarForDate(today),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.timer_fill,
            label: wmText(isKm, 'Focus 25m', 'ផ្តោត 25នាទី'),
            fg: wm.infoFg,
            bg: wm.infoBg,
            border: wm.infoBorder,
            onTap: () => _selectTab(3),
          ),
        ],
      ),
    );
  }

  Widget _buildNovaAssistantCard() {
    final isKm = state.isKhmer;
    final brief = state.standupBrief;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const ValueKey('home-nova-ai-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF3B2F87)]
              : const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF818CF8)
              .withValues(alpha: isDark ? 0.34 : 0.24),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5)
                .withValues(alpha: isDark ? 0.28 : 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 0.8,
                  ),
                ),
                child: const Icon(
                  CupertinoIcons.sparkles,
                  color: Color(0xFFC4B5FD),
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            wmText(isKm, 'Nova AI Copilot', 'ជំនួយការ Nova AI'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'AI',
                            style: TextStyle(
                              color: Color(0xFFE0E7FF),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wmText(
                        isKm,
                        'Synced chat, Magic Breakdown & Daily Standup',
                        'ជជែក AI បំបែកកិច្ចការ និងសង្ខេបប្រចាំថ្ងៃ',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (brief != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brief.headline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (brief.focusAdvice.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      brief.focusAdvice,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => showNovaAiSheet(
                  context,
                  state: state,
                  onOpenTask: _viewDetail,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF312E81),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(CupertinoIcons.chat_bubble_2_fill, size: 15),
                label: Text(
                  wmText(isKm, 'Ask Nova', 'សួរ Nova'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: state.loadingStandup
                    ? null
                    : () => unawaited(state.loadStandupBrief()),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: state.loadingStandup
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(CupertinoIcons.sun_max_fill, size: 15),
                label: Text(
                  wmText(isKm, 'Daily Standup', 'សង្ខេបថ្ងៃនេះ'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 3. "Today's Plan" Timeline Card
}
