import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/network/api_client.dart';
import 'features/home/screens/splash_screen.dart';
import 'core/providers/fcm_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase natively
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    const ProviderScope(
      child: KodejiApp(),
    ),
  );
}

class KodejiApp extends ConsumerStatefulWidget {
  const KodejiApp({super.key});

  @override
  ConsumerState<KodejiApp> createState() => _KodejiAppState();
}

class _KodejiAppState extends ConsumerState<KodejiApp> {
  @override
  void initState() {
    super.initState();
    _setupPushNotifications();
  }

  /// Sends diagnostic logs to the backend to help troubleshoot production issues
  Future<void> _reportLog(String message, [dynamic error]) async {
    try {
      final body = {
        'message': message,
        'error': error?.toString(),
        'timestamp': DateTime.now().toIso8601String(),
        'platform': defaultTargetPlatform.toString(),
      };
      await http.post(
        Uri.parse('${ApiClient.baseUrl}/log'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
    } catch (e) {
      debugPrint('FCM Logging: Failed to send remote log: $e');
    }
  }

  /// Handles permissions and token generation safely on mobile devices
  Future<void> _setupPushNotifications() async {
    if (kIsWeb) {
      print('FCM: Web target detected. Skipping mobile push notifications registration.');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;

      // 1. Request user permission (mainly for iOS and Android 13+)
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // 2. Retrieve the token directly (bypassing the restrictive check for older Android overlays)
      final token = await messaging.getToken();

      if (token != null) {
        print('FCM: Native Mobile Token generated: $token');
        
        // --- INSTILL TOKEN TO PROVIDER SO OTHER SCREENS CAN ACCESS IT ---
        ref.read(fcmTokenProvider.notifier).state = token;
        // -----------------------------------------------------------------

        await _reportLog('FCM: Token generated successfully on device. Length: ${token.length}');
        await _syncTokenWithServer(token);
      } else {
        print('FCM: Native Mobile Token is null.');
        await _reportLog('FCM: Token generated on device is null.');
      }

      // 3. Listen to incoming foreground notifications
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (message.notification != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${message.notification!.title}: ${message.notification!.body}'),
              backgroundColor: AppTheme.primary,
            ),
          );
        }
      });
    } catch (e) {
      print('FCM: Initialization failed: $e');
      await _reportLog('FCM: Initialization failed', e);
    }
  }

  /// Sends the native FCM token and current preferences to the backend
  Future<void> _syncTokenWithServer(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final framework = prefs.getString('framework') ?? 'flutter';
      final language = prefs.getString('language') ?? 'fr';

      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/user/config'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fcm_token': token,
          'framework_active': framework,
          'language': language,
        }),
      );

      if (response.statusCode == 200) {
        print('FCM: Token synchronized successfully with backend.');
        await _reportLog('FCM: Token synchronized successfully with backend.');
      } else {
        print('FCM: Backend returned error code: ${response.statusCode}');
        await _reportLog('FCM: Backend returned error code: ${response.statusCode}. Body: ${response.body}');
      }
    } catch (e) {
      print('FCM: Failed to synchronize token with server: $e');
      await _reportLog('FCM: Failed to synchronize token with server', e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kodeji',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}