enum EntryType { schedule, todo }

enum EntryOwner { me, partner, shared }

class CalendarEntry {
  const CalendarEntry({
    required this.id,
    required this.title,
    required this.date,
    required this.type,
    required this.owner,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final DateTime date;
  final EntryType type;
  final EntryOwner owner;
  final bool isCompleted;

  CalendarEntry copyWith({bool? isCompleted}) {
    return CalendarEntry(
      id: id,
      title: title,
      date: date,
      type: type,
      owner: owner,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}
