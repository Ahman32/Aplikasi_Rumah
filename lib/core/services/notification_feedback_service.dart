import 'package:flutter/services.dart';

class NotificationFeedbackService {
  static const MethodChannel _channel = MethodChannel('app/notification_feedback');

  /// Memainkan suara notifikasi sistem dan pola getaran yang jelas.
  static Future<void> trigger() async {
    try {
      await _channel.invokeMethod<bool>('triggerAlert');
    } catch (_) {
      // Fallback untuk platform selain Android
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.heavyImpact();
    }
  }
}
