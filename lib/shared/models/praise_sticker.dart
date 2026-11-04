enum PraiseRecipient { me, wife }

class PraiseSticker {
  const PraiseSticker({
    required this.id,
    required this.reason,
    required this.createdAt,
    required this.recipient,
  });

  final String id;
  final String reason;
  final DateTime createdAt;
  final PraiseRecipient recipient;
}
