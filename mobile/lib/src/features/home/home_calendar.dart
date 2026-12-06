part of 'home_shell.dart';

extension _HomeCalendar on _HomeShellState {
  List<Widget> _calendar() {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final datesWithTasks = state.tasks.map((task) => task.dueDate).toSet();
    final selected = _sorted(
      state.tasks.where((t) => t.dueDate == _selectedDay),
    );
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            WorkspacePageHeader(
              eyebrow: wmText(
                state.isKhmer,
                'SCHEDULE & DEADLINES',
                'កាលវិភាគ និងថ្ងៃផុតកំណត់',
              ),
              title: wmText(state.isKhmer, 'Calendar', 'ប្រតិទិន'),
              subtitle: wmText(
                state.isKhmer,
                'Track your schedule & deadlines',
                'តាមដានកាលវិភាគ និងថ្ងៃផុតកំណត់របស់អ្នក',
              ),
              eyebrowColor: const Color(0xFF3864ED),
            ),
            const SizedBox(height: 16),
            Builder(
              builder: (calCtx) {
                final wm = calCtx.wm;
                return Container(
                  decoration: wm.cardDecoration(radius: 20, borderWidth: 1.1),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_month),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: wm.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          // Quick "Today" jump button
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: wm.brandForeground,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              backgroundColor: wm.brandSoftBg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                _openCalendarForDate(DateTime.now()),
                            icon: const Icon(
                              CupertinoIcons.calendar_today,
                              size: 14,
                            ),
                            label: const Text(
                              'Today',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: wm.bgMuted,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: wm.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Previous month',
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _updateView(
                                    () => _month = DateTime(
                                      _month.year,
                                      _month.month - 1,
                                    ),
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.chevron_left,
                                    size: 18,
                                    color: wm.textPrimary,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 18,
                                  color: wm.border,
                                ),
                                IconButton(
                                  tooltip: 'Next month',
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => _updateView(
                                    () => _month = DateTime(
                                      _month.year,
                                      _month.month + 1,
                                    ),
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 18,
                                    color: wm.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (final day in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                            Expanded(
                              child: Center(
                                child: Text(
                                  day,
                                  style: TextStyle(
                                    color: wm.textMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AnimatedSize(
                        duration: motionDuration(context),
                        alignment: Alignment.topCenter,
                        child: MotionSwitcher(
                          child: GridView.builder(
                            key: ValueKey(_month),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 2,
                                  childAspectRatio: .85,
                                ),
                            itemCount: ((days + offset + 6) ~/ 7) * 7,
                            itemBuilder: (context, index) {
                              final day = index - offset + 1;
                              if (day < 1 || day > days) {
                                return const SizedBox.shrink();
                              }
                              final date = DateTime(
                                first.year,
                                first.month,
                                day,
                              );
                              final active = date == _selectedDay;
                              final hasTasks = datesWithTasks.contains(date);
                              final isToday = date == dateOnly(DateTime.now());
                              return Semantics(
                                label: DateFormat('MMMM d, yyyy').format(date),
                                selected: active,
                                button: true,
                                child: InkWell(
                                  onTap: () =>
                                      _updateView(() => _selectedDay = date),
                                  borderRadius: BorderRadius.circular(12),
                                  child: AnimatedContainer(
                                    duration: motionDuration(context, 160),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? wm.brand
                                          : isToday
                                          ? wm.brandSoftBg
                                          : null,
                                      borderRadius: BorderRadius.circular(12),
                                      border: isToday && !active
                                          ? Border.all(
                                              color: wm.brandSoftBorder,
                                            )
                                          : null,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '$day',
                                          style: TextStyle(
                                            color: active
                                                ? Colors.white
                                                : isToday
                                                ? wm.brandForeground
                                                : wm.textPrimary,
                                            fontWeight: active || isToday
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: hasTasks
                                                ? active
                                                      ? Colors.white
                                                      : wm.brandForeground
                                                : Colors.transparent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (dayHdrCtx) {
                final wm = dayHdrCtx.wm;
                return Row(
                  children: [
                    Expanded(
                      child: _section(
                        _selectedDay == dateOnly(DateTime.now())
                            ? 'Today • ${DateFormat('EEEE, MMM d').format(_selectedDay)}'
                            : _selectedDay ==
                                  dateOnly(
                                    DateTime.now().add(const Duration(days: 1)),
                                  )
                            ? 'Tomorrow • ${DateFormat('EEEE, MMM d').format(_selectedDay)}'
                            : DateFormat('EEEE, MMM d, yyyy')
                                  .format(_selectedDay),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected.isNotEmpty
                            ? wm.brandSoftBg
                            : wm.bgMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${selected.length} tasks',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected.isNotEmpty
                              ? wm.brandForeground
                              : wm.textMuted,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      if (state.busy)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 18),
            child: TaskLoadingPlaceholder(),
          ),
        )
      else
        _cards(
          selected,
          emptyTitle: 'Your day is clear',
          emptyMessage: 'No tasks are due on this date.',
        ),
    ];
  }
}
