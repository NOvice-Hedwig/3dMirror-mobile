import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_profile.dart';
import '../services/api/api_http.dart';
import '../services/api/profile_api.dart';

/// Overridden in tests with a ProfileApi on a fake client.
final profileApiProvider = Provider<ProfileApi>((ref) => ProfileApi(ApiHttp.instance));

/// The signed-in account's profile. Invalidate after saving it; reset when the session ends.
final profileProvider = FutureProvider<UserProfile>(
    (ref) => ref.watch(profileApiProvider).fetchMe());
