import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/supplement_plan.dart';
import '../services/api/api_http.dart';
import '../services/api/supplement_api.dart';

/// Overridden in tests with a SupplementApi on a fake client.
final supplementApiProvider = Provider<SupplementApi>((ref) => SupplementApi(ApiHttp.instance));

/// The signed-in account's plan. Invalidate after changing it (with todaySupplementsProvider).
/// Reloads by itself when the app returns to the foreground, so a change made on another
/// device shows up.
final supplementPlanProvider = FutureProvider<List<SupplementPlanItem>>((ref) {
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  return ref.watch(supplementApiProvider).fetchPlan();
});

/// Today's planned supplements and which are logged. Invalidate after logging a supplement
/// or changing the plan. Reloads by itself when the app returns to the foreground, so "today"
/// is right after midnight or a timezone change.
final todaySupplementsProvider = FutureProvider<TodaySupplements>((ref) {
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  return ref.watch(supplementApiProvider).fetchToday();
});
