import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../models/ai_models.dart';
import '../../models/task.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../onboarding/workspace_onboarding_screen.dart';

part 'nova_quick_chip.dart';

Future<void> showNovaAiSheet(
  BuildContext context, {
  required AppState state,
  String? initialPrompt,
  ValueChanged<Task>? onOpenTask,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.92,
      child: NovaAiSheet(
        state: state,
        initialPrompt: initialPrompt,
        onOpenTask: onOpenTask,
      ),
    ),
  );
}

class NovaAiSheet extends StatefulWidget {
  const NovaAiSheet({
    super.key,
    required this.state,
    this.initialPrompt,
    this.onOpenTask,
  });

  final AppState state;
  final String? initialPrompt;
  final ValueChanged<Task>? onOpenTask;

  @override
  State<NovaAiSheet> createState() => _NovaAiSheetState();
}

class _NovaAiSheetState extends State<NovaAiSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final Set<String> _confirmingDrafts = {};
  final Set<int> _undoingTasks = {};
  String? _error;

  AppState get state => widget.state;
  bool get _isKm => state.isKhmer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await state.loadAiHistory();
        _scrollToBottom();
      } catch (_) {}
      final prompt = widget.initialPrompt?.trim();
      if (prompt != null && prompt.isNotEmpty && mounted) {
        if (prompt.endsWith(':') || prompt.endsWith('៖')) {
          _input.text = '$prompt ';
          _input.selection = TextSelection.collapsed(
            offset: _input.text.length,
          );
        } else {
          await _send(prompt);
        }
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _input.text).trim();
    if (text.isEmpty || state.sendingAiChat) return;
    setState(() => _error = null);
    HapticFeedback.lightImpact();
    _scrollToBottom();
    try {
      await state.sendAiChat(text);
      if (mounted && overrideText == null && _input.text.trim() == text) {
        _input.clear();
      }
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = switch (e) {
          ApiException(statusCode: 404) => wmText(
            _isKm,
            'Nova is unavailable on this server until it is updated.',
            'Nova នឹងអាចប្រើបានបន្ទាប់ពីម៉ាស៊ីនមេត្រូវបានអាប់ដេត។',
          ),
          ApiException(:final message) => message,
          _ => wmText(
            _isKm,
            'Could not reach Nova right now. Please try again.',
            'មិនអាចទាក់ទង Nova បានទេឥឡូវនេះ។ សូមព្យាយាមម្តងទៀត។',
          ),
        };
      });
    }
  }

  Future<void> _confirmDraft(String draftId) async {
    if (!_confirmingDrafts.add(draftId)) return;
    setState(() => _error = null);
    HapticFeedback.mediumImpact();
    try {
      await state.confirmAiDraft(draftId);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is ApiException
              ? e.message
              : wmText(
                  _isKm,
                  'Could not confirm this draft.',
                  'មិនអាចបញ្ជាក់ការបង្កើតកិច្ចការនេះបានទេ។',
                );
        });
      }
    } finally {
      _confirmingDrafts.remove(draftId);
      if (mounted) setState(() {});
    }
  }

  Future<void> _undoTask(int taskId) async {
    if (!_undoingTasks.add(taskId)) return;
    setState(() => _error = null);
    try {
      await state.undoAiTask(taskId);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is ApiException
              ? e.message
              : wmText(
                  _isKm,
                  'Could not undo task.',
                  'មិនអាចត្រឡប់ការបង្កើតបានទេ។',
                );
        });
      }
    } finally {
      _undoingTasks.remove(taskId);
      if (mounted) setState(() {});
    }
  }

  Future<void> _clearHistory() async {
    try {
      await state.clearAiChat();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is ApiException
              ? e.message
              : wmText(
                  _isKm,
                  'Could not clear history.',
                  'មិនអាចសម្អាតប្រវត្តិបានទេ។',
                );
        });
      }
    }
  }

  void _handleChipPrompt(String prompt) {
    if (prompt == 'standup' || prompt == 'overdue') {
      _send(prompt);
    } else {
      _input.text = prompt;
      _input.selection = TextSelection.collapsed(offset: prompt.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final sheetBg = wm.bgElevated;
    final cardBg = wm.bgSubtle;
    final borderColor = wm.border;
    final textColor = wm.textPrimary;
    final subColor = wm.textMuted;

    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final messages = state.aiMessages;
        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF5B4DFF), Color(0xFF8B5CF6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        CupertinoIcons.sparkles,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nova AI',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  wmText(
                                    _isKm,
                                    'Synced Assistant · Web & Mobile',
                                    'ជំនួយការ AI · Sync Web & Mobile',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: subColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: wmText(_isKm, 'Personalize Nova', 'កំណត់ Nova'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WorkspaceOnboardingScreen(
                              state: state,
                              allowDismiss: true,
                              initialStep: 3,
                            ),
                          ),
                        );
                      },
                      icon: Icon(
                        CupertinoIcons.slider_horizontal_3,
                        color: subColor,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: wmText(_isKm, 'Clear chat', 'សម្អាតប្រវត្តិ'),
                      onPressed: messages.isEmpty ? null : _clearHistory,
                      icon: Icon(
                        CupertinoIcons.trash,
                        color: subColor,
                        size: 19,
                      ),
                    ),
                    IconButton(
                      tooltip: wmText(_isKm, 'Close', 'បិទ'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        color: subColor,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: borderColor),
              if (_error != null)
                Container(
                  width: double.infinity,
                  color: wm.dangerBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: wm.dangerFg,
                    ),
                  ),
                ),
              Expanded(
                child: state.loadingAiChat && messages.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : messages.isEmpty
                    ? _buildEmptyWelcome(
                        cardBg,
                        borderColor,
                        textColor,
                        subColor,
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            messages.length + (state.sendingAiChat ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= messages.length) {
                            return _buildTypingBubble(
                              cardBg,
                              borderColor,
                              subColor,
                            );
                          }
                          return _buildMessageBubble(
                            messages[index],
                            cardBg: cardBg,
                            borderColor: borderColor,
                            textColor: textColor,
                            subColor: subColor,
                          );
                        },
                      ),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    _QuickChip(
                      label: wmText(_isKm, '☀️ Standup', '☀️ សង្ខេបថ្ងៃនេះ'),
                      onTap: () => _handleChipPrompt('standup'),
                    ),
                    _QuickChip(
                      label: wmText(_isKm, '⚠️ Overdue', '⚠️ ហួសកំណត់'),
                      onTap: () => _handleChipPrompt('overdue'),
                    ),
                    _QuickChip(
                      label: wmText(_isKm, '➕ New Task', '➕ កិច្ចការថ្មី'),
                      onTap: () => _handleChipPrompt(
                        _isKm ? 'បង្កើតកិច្ចការ៖ ' : 'create task: ',
                      ),
                    ),
                    _QuickChip(
                      label: wmText(_isKm, '📋 Breakdown', '📋 បំបែកជំហាន'),
                      onTap: () =>
                          _handleChipPrompt(_isKm ? 'បំបែក៖ ' : 'breakdown: '),
                    ),
                    _QuickChip(
                      label: wmText(_isKm, '💻 Learn IT', '💻 រៀន IT'),
                      onTap: () => _handleChipPrompt(
                        _isKm
                            ? 'បង្រៀនខ្ញុំអំពីប្រធានបទ IT៖ '
                            : 'Teach me an IT topic: ',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: EdgeInsets.fromLTRB(
                  14,
                  10,
                  14,
                  12 + MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: sheetBg,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(fontSize: 14, color: textColor),
                        decoration: InputDecoration(
                          hintText: wmText(
                            _isKm,
                            'Ask Nova or type "create task: ..."',
                            'សួរ Nova ឬវាយ "បង្កើតកិច្ចការ៖ ..."',
                          ),
                          hintStyle: TextStyle(fontSize: 13.5, color: subColor),
                          filled: true,
                          fillColor: cardBg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: state.sendingAiChat ? null : () => _send(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                        backgroundColor: brandPurple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: state.sendingAiChat
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              CupertinoIcons.arrow_up,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyWelcome(
    Color cardBg,
    Color borderColor,
    Color textColor,
    Color subColor,
  ) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: brandPurple.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              CupertinoIcons.sparkles,
              size: 34,
              color: brandPurple,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            wmText(
              _isKm,
              'How can Nova help today?',
              'តើ Nova អាចជួយអ្វីអ្នកនៅថ្ងៃនេះ?',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            wmText(
              _isKm,
              'Your chat history syncs across Web & Mobile. Create tasks with checklists, get daily standups, or ask about work and study.',
              'ប្រវត្តិជជែករបស់អ្នក Sync រវាង Web និង Mobile។ អ្នកអាចបង្កើតកិច្ចការ សុំសង្ខេបប្រចាំថ្ងៃ ឬសួរអំពីការងារ និងការសិក្សា។',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.45, color: subColor),
          ),
        ],
      ),
    ),
  );

  Widget _buildTypingBubble(Color cardBg, Color borderColor, Color subColor) =>
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            wmText(_isKm, 'Nova is thinking…', 'Nova កំពុងគិត…'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: subColor,
            ),
          ),
        ),
      );

  Widget _buildMessageBubble(
    AiChatEntry entry, {
    required Color cardBg,
    required Color borderColor,
    required Color textColor,
    required Color subColor,
  }) {
    final isUser = entry.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? brandPurple : cardBg,
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.message,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: isUser ? Colors.white : textColor,
              ),
            ),
            if (entry.isDraft) ...[
              const SizedBox(height: 10),
              _buildDraftCard(
                entry.actionData!,
                borderColor,
                textColor,
                subColor,
              ),
            ] else if (entry.isCreated) ...[
              const SizedBox(height: 10),
              _buildCreatedCard(
                entry.actionData!,
                borderColor,
                textColor,
                subColor,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDraftCard(
    Map<String, dynamic> data,
    Color borderColor,
    Color textColor,
    Color subColor,
  ) {
    final draftId = data['draft_id'] as String? ?? '';
    final confirming = _confirmingDrafts.contains(draftId);
    final subtasks = (data['subtasks'] as List? ?? [])
        .whereType<Map>()
        .toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: brandPurple.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: brandPurple.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data['title'] as String? ?? 'Task Draft',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (data['category'] != null)
                Text(
                  '#${data['category']}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: brandPurple,
                  ),
                ),
              if (data['priority'] != null)
                Text(
                  '${data['priority']}'.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: subColor,
                  ),
                ),
              if (data['due_date'] != null)
                Text(
                  '${data['due_date']}',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
            ],
          ),
          if (subtasks.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final step in subtasks.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '• ${step['title'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: subColor),
                ),
              ),
            if (subtasks.length > 3)
              Text(
                '+${subtasks.length - 3} more steps',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: brandPurple,
                ),
              ),
          ],
          if (draftId.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: confirming ? null : () => _confirmDraft(draftId),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  backgroundColor: brandPurple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  confirming
                      ? wmText(_isKm, 'Creating…', 'កំពុងបង្កើត…')
                      : wmText(_isKm, 'Confirm & Create', 'បញ្ជាក់ & បង្កើត'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCreatedCard(
    Map<String, dynamic> data,
    Color borderColor,
    Color textColor,
    Color subColor,
  ) {
    final taskId = (data['task_id'] as num?)?.toInt();
    final undoing = taskId != null && _undoingTasks.contains(taskId);
    final match = taskId == null
        ? null
        : state.tasks.where((t) => t.id == taskId).firstOrNull;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.wm.successBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.wm.successBorder),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.checkmark_seal_fill,
            color: context.wm.successFg,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              data['title'] as String? ?? 'Task Created',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
          if (match != null && widget.onOpenTask != null)
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onOpenTask!(match);
              },
              child: Text(wmText(_isKm, 'View', 'មើល')),
            ),
          if (taskId != null)
            TextButton(
              onPressed: undoing ? null : () => _undoTask(taskId),
              child: Text(
                undoing ? '…' : wmText(_isKm, 'Undo', 'ត្រឡប់'),
                style: const TextStyle(color: Color(0xFFE11D48)),
              ),
            ),
        ],
      ),
    );
  }
}
