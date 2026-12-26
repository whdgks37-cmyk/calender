import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:our_calendar/shared/models/calendar_entry.dart';
import 'package:our_calendar/shared/models/praise_sticker.dart';

class AppController extends ChangeNotifier {
  AppController({DateTime? today})
    : today = _dateOnly(today ?? DateTime.now()) {
    selectedDate = this.today;
    visibleMonth = DateTime(this.today.year, this.today.month);

    _listenToCouple();
    _listenToEntries();
    _listenToStickers();
    _listenToWishes();
  }

  static const String coupleId = 'our-home';
  static const int praiseTarget = 30;

  final DateTime today;
  late DateTime selectedDate;
  late DateTime visibleMonth;

  final List<CalendarEntry> _entries = [];
  final List<PraiseSticker> _stickers = [];
  final Map<PraiseRecipient, String> _wishes = {
    PraiseRecipient.me: '주말에 함께 맛있는 저녁 먹기',
    PraiseRecipient.wife: '주말에 함께 맛있는 저녁 먹기',
  };

  String? _husbandUid;
  String? _wifeUid;

  bool _disposed = false;
  String? syncError;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _coupleSubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _entrySubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _stickerSubscription;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _wishSubscription;

  DocumentReference<Map<String, dynamic>> get _coupleRef =>
      FirebaseFirestore.instance.collection('couples').doc(coupleId);

  CollectionReference<Map<String, dynamic>> get _entriesRef =>
      _coupleRef.collection('entries');

  CollectionReference<Map<String, dynamic>> get _stickersRef =>
      _coupleRef.collection('stickers');

  CollectionReference<Map<String, dynamic>> get _wishesRef =>
      _coupleRef.collection('wishes');

  List<CalendarEntry> get entries => List.unmodifiable(_entries);

  List<PraiseSticker> get stickers => List.unmodifiable(_stickers);

  String wishFor(PraiseRecipient recipient) => _wishes[recipient]!;

  bool get isRoleLoaded => _husbandUid != null && _wifeUid != null;

  bool get isHusband =>
      FirebaseAuth.instance.currentUser?.uid == _husbandUid &&
      _husbandUid != null;

  bool get isWife =>
      FirebaseAuth.instance.currentUser?.uid == _wifeUid && _wifeUid != null;

  bool canEditWish(PraiseRecipient recipient) {
    return switch (recipient) {
      PraiseRecipient.me => isHusband,
      PraiseRecipient.wife => isWife,
    };
  }

  // 본인 칭찬판에는 스티커를 붙일 수 없음
  bool canGivePraise(PraiseRecipient recipient) {
    if (recipient == PraiseRecipient.wife) {
      return isHusband;
    }

    return isWife;
  }

  void _notifyIfActive() {
    if (!_disposed) notifyListeners();
  }

  // 남편과 아내의 Firebase UID 실시간 조회
  void _listenToCouple() {
    _coupleSubscription = _coupleRef.snapshots().listen(
      (snapshot) {
        if (_disposed) return;

        final data = snapshot.data();

        _husbandUid = data?['husbandUid'] as String?;
        _wifeUid = data?['wifeUid'] as String?;

        _notifyIfActive();
      },
      onError: (Object error) {
        syncError = '부부 계정 정보 조회 실패: $error';
        debugPrint(syncError);
        _notifyIfActive();
      },
    );
  }

  // 기존 일정 실시간 조회 유지
  void _listenToEntries() {
    _entrySubscription = _entriesRef.snapshots().listen(
      (snapshot) {
        if (_disposed) return;

        final loaded = <CalendarEntry>[];

        for (final doc in snapshot.docs) {
          try {
            final data = doc.data();
            final rawDate = data['date'];

            if (rawDate is! Timestamp) continue;

            final type = EntryType.values.firstWhere(
              (value) => value.name == data['type'],
              orElse: () => EntryType.schedule,
            );

            final owner = EntryOwner.values.firstWhere(
              (value) => value.name == data['owner'],
              orElse: () => EntryOwner.shared,
            );

            var entry = CalendarEntry(
              id: doc.id,
              title: data['title'] as String? ?? '',
              date: _dateOnly(rawDate.toDate()),
              type: type,
              owner: owner,
            );

            if (data['isCompleted'] == true) {
              entry = entry.copyWith(isCompleted: true);
            }

            loaded.add(entry);
          } catch (error) {
            debugPrint('일정 변환 오류: $error');
          }
        }

        _entries
          ..clear()
          ..addAll(loaded);

        _notifyIfActive();
      },
      onError: (Object error) {
        syncError = '일정 조회 실패: $error';
        debugPrint(syncError);
        _notifyIfActive();
      },
    );
  }

  // 칭찬 스티커 실시간 조회
  void _listenToStickers() {
    _stickerSubscription = _stickersRef.snapshots().listen(
      (snapshot) {
        if (_disposed) return;

        final loaded = <PraiseSticker>[];

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final recipientName = data['recipient'];

          if (recipientName != 'me' && recipientName != 'wife') {
            continue;
          }

          final recipient = recipientName == 'me'
              ? PraiseRecipient.me
              : PraiseRecipient.wife;

          final createdAt = data['createdAt'];

          loaded.add(
            PraiseSticker(
              id: doc.id,
              reason: data['reason'] as String? ?? '',
              createdAt: createdAt is Timestamp
                  ? createdAt.toDate()
                  : DateTime.now(),
              recipient: recipient,
            ),
          );
        }

        loaded.sort((a, b) => a.createdAt.compareTo(b.createdAt));

        _stickers
          ..clear()
          ..addAll(loaded);

        _notifyIfActive();
      },
      onError: (Object error) {
        syncError = '스티커 조회 실패: $error';
        debugPrint(syncError);
        _notifyIfActive();
      },
    );
  }

  void _listenToWishes() {
    _wishSubscription = _wishesRef.snapshots().listen(
      (snapshot) {
        if (_disposed) return;

        for (final doc in snapshot.docs) {
          final recipient = switch (doc.id) {
            'me' => PraiseRecipient.me,
            'wife' => PraiseRecipient.wife,
            _ => null,
          };
          final text = doc.data()['text'];
          if (recipient != null && text is String && text.trim().isNotEmpty) {
            _wishes[recipient] = text;
          }
        }

        _notifyIfActive();
      },
      onError: (Object error) {
        syncError = '소원 조회 실패: $error';
        debugPrint(syncError);
        _notifyIfActive();
      },
    );
  }

  Future<bool> updateWish(PraiseRecipient recipient, String text) async {
    final trimmedText = text.trim();
    if (!canEditWish(recipient) ||
        trimmedText.isEmpty ||
        trimmedText.length > 100) {
      syncError = canEditWish(recipient) ? null : '본인의 소원만 수정할 수 있습니다.';
      return false;
    }

    try {
      syncError = null;
      await _wishesRef.doc(recipient.name).set({
        'text': trimmedText,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': FirebaseAuth.instance.currentUser?.uid,
      });
      _wishes[recipient] = trimmedText;
      _notifyIfActive();
      return true;
    } catch (error) {
      syncError = '소원 수정 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
      return false;
    }
  }

  List<CalendarEntry> entriesFor(DateTime date) {
    final result = _entries
        .where((entry) => isSameDate(entry.date, date))
        .toList();

    result.sort((a, b) => a.type.index.compareTo(b.type.index));

    return result;
  }

  void selectDate(DateTime date) {
    selectedDate = _dateOnly(date);
    _notifyIfActive();
  }

  void changeMonth(int offset) {
    visibleMonth = DateTime(visibleMonth.year, visibleMonth.month + offset);

    final lastDay = DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;

    selectedDate = DateTime(
      visibleMonth.year,
      visibleMonth.month,
      selectedDate.day.clamp(1, lastDay),
    );

    _notifyIfActive();
  }

  // 기존 일정 Firebase 저장
  void addEntry({
    required String title,
    required EntryType type,
    required EntryOwner owner,
  }) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;

    final date = selectedDate;

    unawaited(
      _saveEntry(title: trimmedTitle, date: date, type: type, owner: owner),
    );
  }

  Future<void> _saveEntry({
    required String title,
    required DateTime date,
    required EntryType type,
    required EntryOwner owner,
  }) async {
    try {
      await _entriesRef.add({
        'title': title,
        'date': Timestamp.fromDate(date),
        'type': type.name,
        'owner': owner.name,
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      syncError = '일정 저장 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
    }
  }

  Future<bool> updateEntry({
    required String id,
    required String title,
    required EntryType type,
    required EntryOwner owner,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return false;

    try {
      syncError = null;
      await _entriesRef.doc(id).update({
        'title': trimmedTitle,
        'type': type.name,
        'owner': owner.name,
        'isCompleted': type == EntryType.todo
            ? (_entries
                      .where((entry) => entry.id == id)
                      .firstOrNull
                      ?.isCompleted ??
                  false)
            : false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (error) {
      syncError = '일정 수정 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
      return false;
    }
  }

  Future<bool> deleteEntry(String id) async {
    try {
      syncError = null;
      await _entriesRef.doc(id).delete();
      return true;
    } catch (error) {
      syncError = '일정 삭제 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
      return false;
    }
  }

  void toggleTodo(String id) {
    final index = _entries.indexWhere((entry) => entry.id == id);

    if (index < 0) return;

    final entry = _entries[index];

    if (entry.type != EntryType.todo) return;

    unawaited(_updateTodo(id, !entry.isCompleted));
  }

  Future<void> _updateTodo(String id, bool isCompleted) async {
    try {
      await _entriesRef.doc(id).update({'isCompleted': isCompleted});
    } catch (error) {
      syncError = '할 일 수정 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
    }
  }

  // 칭찬판별 스티커 목록
  List<PraiseSticker> stickersFor(PraiseRecipient recipient) {
    return List.unmodifiable(
      _stickers.where((sticker) => sticker.recipient == recipient),
    );
  }

  int praiseCountFor(PraiseRecipient recipient) {
    return _stickers.where((sticker) => sticker.recipient == recipient).length;
  }

  // 상대방 칭찬판에만 Firebase 스티커 저장
  Future<bool> addPraise(String reason, PraiseRecipient recipient) async {
    final trimmedReason = reason.trim();
    final user = FirebaseAuth.instance.currentUser;

    if (user == null ||
        !canGivePraise(recipient) ||
        trimmedReason.isEmpty ||
        trimmedReason.length > 80) {
      return false;
    }

    try {
      syncError = null;

      await _stickersRef.add({
        'reason': trimmedReason,
        'recipient': recipient.name,
        'createdAt': FieldValue.serverTimestamp(),
        'senderUid': user.uid,
      });

      return true;
    } catch (error) {
      syncError = '스티커 저장 실패: $error';
      debugPrint(syncError);
      _notifyIfActive();
      return false;
    }
  }

  static bool isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  void dispose() {
    _disposed = true;
    _coupleSubscription?.cancel();
    _entrySubscription?.cancel();
    _stickerSubscription?.cancel();
    _wishSubscription?.cancel();
    super.dispose();
  }
}
