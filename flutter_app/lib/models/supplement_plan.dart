// The user's supplement plan ("my supplements") and today's checklist, from
// /supplements/plan and /supplements/today (backend/routers/supplements.py).

/// Most plan items per account; the server rejects more (supplement_plan_limit).
const kSupplementPlanMax = 20;

/// Longest supplement name, after trimming (the server's SUPPLEMENT_MAX).
const kSupplementNameMax = 50;

/// ISO weekdays: 1 = Monday … 7 = Sunday.
const kEveryDay = [1, 2, 3, 4, 5, 6, 7];

class SupplementPlanItem {
  final String id;

  /// The stored value: a preset's Chinese value (SupplementValue) or a custom name.
  final String supplement;
  final List<int> daysOfWeek;

  const SupplementPlanItem({required this.id, required this.supplement,
      required this.daysOfWeek});

  bool get everyDay => daysOfWeek.length == 7;

  factory SupplementPlanItem.fromJson(Map<String, dynamic> j) => SupplementPlanItem(
    id: j['id'] as String,
    supplement: j['supplement'] as String,
    daysOfWeek: [for (final d in j['days_of_week'] as List) d as int],
  );
}

/// One of today's planned supplements, and whether it has been logged today.
class TodaySupplement {
  final String id;
  final String supplement;
  final bool done;

  const TodaySupplement({required this.id, required this.supplement, required this.done});

  factory TodaySupplement.fromJson(Map<String, dynamic> j) => TodaySupplement(
    id: j['id'] as String,
    supplement: j['supplement'] as String,
    done: j['done'] as bool,
  );
}

class TodaySupplements {
  /// The user's local date the server used, 'YYYY-MM-DD'.
  final String date;
  final List<TodaySupplement> items;

  const TodaySupplements({required this.date, required this.items});

  List<TodaySupplement> get notLogged => [for (final i in items) if (!i.done) i];

  factory TodaySupplements.fromJson(Map<String, dynamic> j) => TodaySupplements(
    date: j['date'] as String,
    items: [
      for (final i in j['items'] as List) TodaySupplement.fromJson(i as Map<String, dynamic>),
    ],
  );
}
