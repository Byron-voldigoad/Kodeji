import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FcmTokenNotifier extends Notifier<String?> {
  static const _webIdentityKey = 'kodeji_web_identity';

  @override
  String? build() {
    if (kIsWeb) {
      Future.microtask(resolveIdentity);
    }
    return null;
  }

  /// FCM is disabled on web in this project. Use a persistent browser identity
  /// there so quiz and learning data still belong to the same local user.
  Future<String?> resolveIdentity() async {
    if (state != null) return state;
    if (!kIsWeb) return null;

    final prefs = await SharedPreferences.getInstance();
    var identity = prefs.getString(_webIdentityKey);
    if (identity == null) {
      identity = 'web-${DateTime.now().microsecondsSinceEpoch}';
      await prefs.setString(_webIdentityKey, identity);
    }
    state = identity;
    return identity;
  }
}

/// Holds the device FCM token, or a persistent browser identity on web.
final fcmTokenProvider = NotifierProvider<FcmTokenNotifier, String?>(() {
  return FcmTokenNotifier();
});
