import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiClient {
  /// Resolves server base URL dynamically.
  /// On Web, we fall back to localhost.
  /// On Android, we use 10.0.2.2 for emulator.
  static String get baseUrl {
    if (kReleaseMode) {
      return 'https://kodeji-backend.onrender.com/api';
    }
    
    // 1. Check for Web first to avoid "Unsupported operation: Platform" on browsers
    if (kIsWeb) {
      return 'http://localhost:5000/api';
    }
    
    // 2. Only check Platform on native devices
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:5000/api';
    }
    
    return 'http://localhost:5000/api';
  }
}