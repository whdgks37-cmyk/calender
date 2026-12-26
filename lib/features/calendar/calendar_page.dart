import 'package:flutter/material.dart';
import 'package:our_calendar/app/app_controller.dart';
import 'package:our_calendar/shared/models/calendar_entry.dart';

class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final entries = controller.entriesFor(controller.selectedDate);
        return LayoutBuilder(
          builder: (context, constraints) {
            final content = ListView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
              children: [
                _MonthCalendar(controller: controller),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedDateLabel(controller.selectedDate),
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _showEntrySheet(context),
                      icon: const Icon(Icons.add),
                      label: const Text('추가'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  const _EmptyEntries()
                else
                  ...entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EntryCard(
                        entry: entry,
                        onToggle: entry.type == EntryType.todo
                            ? () => controller.toggleTodo(entry.id)
                            : null,
                        onEdit: () => _showEditEntrySheet(context, entry),
                        onDelete: () => _confirmDeleteEntry(context, entry),
                      ),
                    ),
                  ),
              ],
            );

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: content,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showEntrySheet(BuildContext context) async {
    final titleController = TextEditingController();
    var type = EntryType.schedule;
    var owner = EntryOwner.shared;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.viewInsetsOf(context).bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${controller.selectedDate.month}월 ${controller.selectedDate.day}일에 추가',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: '제목',
                      hintText: '예: 병원 예약 또는 분리수거',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<EntryType>(
                    segments: const [
                      ButtonSegment(
                        value: EntryType.schedule,
                        icon: Icon(Icons.event_outlined),
                        label: Text('일정'),
                      ),
                      ButtonSegment(
                        value: EntryType.todo,
                        icon: Icon(Icons.check_circle_outline),
                        label: Text('할 일'),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (value) {
                      setModalState(() => type = value.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<EntryOwner>(
                    initialValue: owner,
                    decoration: const InputDecoration(labelText: '누구의 일정인가요?'),
                    items: const [
                      DropdownMenuItem(value: EntryOwner.me, child: Text('나')),
                      DropdownMenuItem(
                        value: EntryOwner.partner,
                        child: Text('배우자'),
                      ),
                      DropdownMenuItem(
                        value: EntryOwner.shared,
                        child: Text('우리 둘'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setModalState(() => owner = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      if (titleController.text.trim().isEmpty) return;
                      controller.addEntry(
                        title: titleController.text,
                        type: type,
                        owner: owner,
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('저장'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    titleController.dispose();
  }

  Future<void> _showEditEntrySheet(
    BuildContext context,
    CalendarEntry entry,
  ) async {
    final titleController = TextEditingController(text: entry.title);
    var type = entry.type;
    var owner = entry.owner;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '일정 수정',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                autofocus: true,
                enabled: !saving,
                decoration: const InputDecoration(labelText: '제목'),
              ),
              const SizedBox(height: 14),
              SegmentedButton<EntryType>(
                segments: const [
                  ButtonSegment(
                    value: EntryType.schedule,
                    icon: Icon(Icons.event_outlined),
                    label: Text('일정'),
                  ),
                  ButtonSegment(
                    value: EntryType.todo,
                    icon: Icon(Icons.check_circle_outline),
                    label: Text('할 일'),
                  ),
                ],
                selected: {type},
                onSelectionChanged: saving
                    ? null
                    : (value) => setSheetState(() => type = value.first),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<EntryOwner>(
                initialValue: owner,
                decoration: const InputDecoration(labelText: '누구의 일정인가요?'),
                items: const [
                  DropdownMenuItem(value: EntryOwner.me, child: Text('나')),
                  DropdownMenuItem(
                    value: EntryOwner.partner,
                    child: Text('배우자'),
                  ),
                  DropdownMenuItem(
                    value: EntryOwner.shared,
                    child: Text('우리 둘'),
                  ),
                ],
                onChanged: saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setSheetState(() => owner = value);
                        }
                      },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (titleController.text.trim().isEmpty) return;
                        setSheetState(() => saving = true);
                        final success = await controller.updateEntry(
                          id: entry.id,
                          title: titleController.text,
                          type: type,
                          owner: owner,
                        );
                        if (!sheetContext.mounted) return;
                        if (success) {
                          Navigator.of(sheetContext).pop();
                        } else {
                          setSheetState(() => saving = false);
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                controller.syncError ?? '일정을 수정하지 못했습니다.',
                              ),
                            ),
                          );
                        }
                      },
                child: Text(saving ? '저장 중...' : '수정 완료'),
              ),
            ],
          ),
        ),
      ),
    );

    titleController.dispose();
  }

  Future<void> _confirmDeleteEntry(
    BuildContext context,
    CalendarEntry entry,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('일정 삭제'),
        content: Text('“${entry.title}”을(를) 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !context.mounted) return;
    final success = await controller.deleteEntry(entry.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? '일정을 삭제했습니다.' : controller.syncError ?? '일정을 삭제하지 못했습니다.',
        ),
      ),
    );
  }

  String _selectedDateLabel(DateTime date) {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    return '${date.month}월 ${date.day}일 ${weekdays[date.weekday - 1]}요일';
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final month = controller.visibleMonth;
    final firstDay = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingDays = firstDay.weekday % 7;
    final cellCount = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    return Card(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage('assets/images/calendar_background.jpg'),
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.1),
            colorFilter: ColorFilter.mode(
              Colors.white.withValues(alpha: 0.82),
              BlendMode.srcOver,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '이전 달',
                    onPressed: () => controller.changeMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${month.year}년 ${month.month}월',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: '다음 달',
                    onPressed: () => controller.changeMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: const ['일', '월', '화', '수', '목', '금', '토']
                    .map(
                      (label) => Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 0.86,
                ),
                itemCount: cellCount,
                itemBuilder: (context, index) {
                  final day = index - leadingDays + 1;
                  if (day < 1 || day > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final date = DateTime(month.year, month.month, day);
                  final selected = AppController.isSameDate(
                    date,
                    controller.selectedDate,
                  );
                  final today = AppController.isSameDate(
                    date,
                    controller.today,
                  );
                  final entries = controller.entriesFor(date);
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => controller.selectDate(date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: selected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        border: today
                            ? Border.all(
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontWeight: selected || today
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 2,
                            children: entries.take(3).map((entry) {
                              return Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: _ownerColor(entry.owner),
                                  shape: BoxShape.circle,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                children: [
                  _Legend(color: Color(0xFF6E4B8B), label: '나'),
                  _Legend(color: Color(0xFFE76F9A), label: '배우자'),
                  _Legend(color: Color(0xFF2A9D8F), label: '우리 둘'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
    this.onToggle,
  });

  final CalendarEntry entry;
  final VoidCallback? onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isTodo = entry.type == EntryType.todo;
    return Card(
      color: Theme.of(context).colorScheme.surface,
      child: ListTile(
        onTap: onToggle,
        leading: CircleAvatar(
          backgroundColor: _ownerColor(entry.owner).withValues(alpha: 0.16),
          foregroundColor: _ownerColor(entry.owner),
          child: Icon(
            isTodo ? Icons.check_circle_outline : Icons.event_outlined,
          ),
        ),
        title: Text(
          entry.title,
          style: TextStyle(
            decoration: entry.isCompleted ? TextDecoration.lineThrough : null,
            color: entry.isCompleted
                ? Theme.of(context).colorScheme.outline
                : null,
          ),
        ),
        subtitle: Text(
          '${isTodo ? '할 일' : '일정'} · ${_ownerLabel(entry.owner)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isTodo)
              Checkbox(
                value: entry.isCompleted,
                onChanged: (_) => onToggle?.call(),
              ),
            PopupMenuButton<String>(
              tooltip: '일정 메뉴',
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('수정'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                    ),
                    title: Text(
                      '삭제',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyEntries extends StatelessWidget {
  const _EmptyEntries();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surface,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Column(
          children: [
            Icon(Icons.event_available_outlined, size: 42),
            SizedBox(height: 10),
            Text('아직 등록된 일정이 없어요.'),
            SizedBox(height: 4),
            Text('둘이 함께 기억할 일을 추가해 보세요.'),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

Color _ownerColor(EntryOwner owner) {
  return switch (owner) {
    EntryOwner.me => const Color(0xFF6E4B8B),
    EntryOwner.partner => const Color(0xFFE76F9A),
    EntryOwner.shared => const Color(0xFF2A9D8F),
  };
}

String _ownerLabel(EntryOwner owner) {
  return switch (owner) {
    EntryOwner.me => '나',
    EntryOwner.partner => '배우자',
    EntryOwner.shared => '우리 둘',
  };
}
