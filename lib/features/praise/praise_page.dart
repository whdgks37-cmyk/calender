import 'package:flutter/material.dart';
import 'package:our_calendar/app/app_controller.dart';
import 'package:our_calendar/shared/models/praise_sticker.dart';

class PraisePage extends StatefulWidget {
  const PraisePage({super.key, required this.controller});

  final AppController controller;

  @override
  State<PraisePage> createState() => _PraisePageState();
}

class _PraisePageState extends State<PraisePage> {
  PraiseRecipient _recipient = PraiseRecipient.me;

  AppController get controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final stickers = controller.stickersFor(_recipient);
        final praiseCount = controller.praiseCountFor(_recipient);

        final canGive = controller.canGivePraise(_recipient);
        final hasReachedTarget = praiseCount >= AppController.praiseTarget;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
              children: [
                SegmentedButton<PraiseRecipient>(
                  segments: const [
                    ButtonSegment(
                      value: PraiseRecipient.me,
                      icon: Icon(Icons.person_outline),
                      label: Text('남편'),
                    ),
                    ButtonSegment(
                      value: PraiseRecipient.wife,
                      icon: Icon(Icons.favorite_outline),
                      label: Text('아내'),
                    ),
                  ],
                  selected: {_recipient},
                  onSelectionChanged: (value) {
                    setState(() => _recipient = value.first);
                  },
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 14),

                _WishCard(
                  recipient: _recipient,
                  praiseCount: praiseCount,
                  wish: controller.wishFor(_recipient),
                  onEdit: controller.canEditWish(_recipient)
                      ? () => _showWishSheet(context, _recipient)
                      : null,
                ),

                const SizedBox(height: 16),

                _StickerBoard(recipient: _recipient, praiseCount: praiseCount),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: canGive
                      ? () => _showPraiseSheet(context, _recipient)
                      : null,
                  icon: const Icon(Icons.favorite),
                  label: Text('${_recipientLabel(_recipient)}에게 스티커 붙이기'),
                ),

                if (!canGive)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      controller.isRoleLoaded
                          ? '상대방의 칭찬판에만 스티커를 붙일 수 있어요.'
                          : '사용자 권한을 확인하고 있어요.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),

                if (hasReachedTarget)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      '스티커 30개 목표를 달성했어요! 계속 칭찬할 수 있어요. 🎉',
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: 24),

                Text(
                  '${_recipientLabel(_recipient)}의 칭찬 목록',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 10),

                if (stickers.isEmpty)
                  Text(
                    '${_recipientLabel(_recipient)}에게 '
                    '첫 번째 칭찬을 남겨 보세요.',
                  )
                else
                  ...stickers.reversed.map(
                    (sticker) => Card(
                      color: Theme.of(context).colorScheme.surface,
                      child: ListTile(
                        leading: const CircleAvatar(child: Text('💜')),
                        title: Text(sticker.reason),
                        subtitle: Text(
                          '${sticker.createdAt.month}월 '
                          '${sticker.createdAt.day}일에 받은 칭찬',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showPraiseSheet(
    BuildContext context,
    PraiseRecipient recipient,
  ) async {
    final reasonController = TextEditingController();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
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
                    '${_recipientLabel(recipient)}에게 칭찬하기',
                    style: Theme.of(sheetContext).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_recipientLabel(recipient)}가 '
                    '오늘 잘한 일을 남겨 주세요.',
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: reasonController,
                    autofocus: true,
                    enabled: !saving,
                    maxLength: 80,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: '칭찬 사유',
                      hintText: '예: 피곤한데도 설거지해 줘서 고마워',
                    ),
                  ),

                  const SizedBox(height: 12),

                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (reasonController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('칭찬 내용을 입력해 주세요.'),
                                ),
                              );
                              return;
                            }

                            setSheetState(() => saving = true);

                            final success = await controller.addPraise(
                              reasonController.text,
                              recipient,
                            );

                            if (!sheetContext.mounted) return;

                            if (success) {
                              Navigator.of(sheetContext).pop();

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('칭찬 스티커를 붙였어요!')),
                              );
                            } else {
                              setSheetState(() => saving = false);

                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    controller.syncError ??
                                        '스티커를 붙일 수 없어요. '
                                            '로그인 상태와 권한을 확인해 주세요.',
                                  ),
                                ),
                              );
                            }
                          },
                    child: Text(saving ? '저장 중...' : '스티커 붙이기'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    reasonController.dispose();
  }

  Future<void> _showWishSheet(
    BuildContext context,
    PraiseRecipient recipient,
  ) async {
    final wishController = TextEditingController(
      text: controller.wishFor(recipient),
    );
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
                '${_recipientLabel(recipient)}의 소원 수정',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: wishController,
                autofocus: true,
                enabled: !saving,
                maxLength: 100,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '소원',
                  hintText: '스티커 30개를 모으면 이루고 싶은 소원',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (wishController.text.trim().isEmpty) return;
                        setSheetState(() => saving = true);
                        final success = await controller.updateWish(
                          recipient,
                          wishController.text,
                        );
                        if (!sheetContext.mounted) return;
                        if (success) {
                          Navigator.of(sheetContext).pop();
                        } else {
                          setSheetState(() => saving = false);
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                controller.syncError ?? '소원을 수정하지 못했습니다.',
                              ),
                            ),
                          );
                        }
                      },
                child: Text(saving ? '저장 중...' : '소원 저장'),
              ),
            ],
          ),
        ),
      ),
    );

    wishController.dispose();
  }
}

class _WishCard extends StatelessWidget {
  const _WishCard({
    required this.recipient,
    required this.praiseCount,
    required this.wish,
    required this.onEdit,
  });

  final PraiseRecipient recipient;
  final int praiseCount;
  final String wish;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final completed = praiseCount >= AppController.praiseTarget;

    return Card(
      color: completed
          ? Theme.of(context).colorScheme.tertiaryContainer
          : Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: Text(
                completed ? '🎉' : '✨',
                style: const TextStyle(fontSize: 28),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    completed
                        ? '${_recipientLabel(recipient)}의 소원 달성!'
                        : '${_recipientLabel(recipient)}의 다음 소원',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    wish,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: '소원 수정',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
      ),
    );
  }
}

class _StickerBoard extends StatelessWidget {
  const _StickerBoard({required this.recipient, required this.praiseCount});

  final PraiseRecipient recipient;
  final int praiseCount;

  static const rows = [3, 4, 5, 6, 5, 4, 2, 1];

  @override
  Widget build(BuildContext context) {
    var index = 0;

    return Card(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_recipientLabel(recipient)}의 칭찬판',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '$praiseCount / ${AppController.praiseTarget}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            LinearProgressIndicator(
              value: (praiseCount / AppController.praiseTarget).clamp(0, 1),
              borderRadius: BorderRadius.circular(99),
              minHeight: 8,
            ),

            const SizedBox(height: 20),

            const Text('🌿', style: TextStyle(fontSize: 30)),

            for (final count in rows)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(count, (_) {
                  final filled = index < praiseCount;
                  index++;

                  return Semantics(
                    label: filled ? '붙인 칭찬 스티커' : '빈 칭찬 칸',
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: filled ? null : const Color(0xFFF3E8F5),
                        image: filled
                            ? const DecorationImage(
                                image: AssetImage(
                                  'assets/images/praise_sticker.jpg',
                                ),
                                fit: BoxFit.cover,
                              )
                            : null,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: filled
                              ? const Color(0xFFE76F9A)
                              : const Color(0xFFD7C6DE),
                          width: filled ? 1.5 : 1,
                        ),
                        boxShadow: filled
                            ? const [
                                BoxShadow(
                                  color: Color(0x44E76F9A),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}

String _recipientLabel(PraiseRecipient recipient) {
  return switch (recipient) {
    PraiseRecipient.me => '남편',
    PraiseRecipient.wife => '아내',
  };
}
