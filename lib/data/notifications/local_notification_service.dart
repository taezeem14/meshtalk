import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Privacy-preserving offline local notification service.
///
/// Displays only the sender's local display name (NEVER message plaintext on
/// lock screens) so seized/locked devices do not expose chat contents.
abstract interface class LocalNotificationService {
  Future<void> initialize();
  Future<void> showIncomingMessageNotification({
    required String senderDisplayName,
    required String conversationId,
  });
  Future<void> cancelAll();
}

/// Android implementation backed by `flutter_local_notifications`.
final class FlutterLocalNotificationService
    implements LocalNotificationService {
  FlutterLocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'meshtalk_messages';
  static const String _channelName = 'MeshTalk Messages';
  static const String _channelDescription =
      'Offline incoming encrypted message notifications.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  int _notificationId = 1000;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  @override
  Future<void> showIncomingMessageNotification({
    required String senderDisplayName,
    required String conversationId,
  }) async {
    if (!_initialized) {
      await initialize();
    }
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.private,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(
      _notificationId++,
      senderDisplayName,
      'New encrypted mesh message',
      details,
      payload: conversationId,
    );
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// No-op implementation used in unit/widget tests.
final class NoopLocalNotificationService implements LocalNotificationService {
  final List<(String senderName, String conversationId)> shown =
      <(String, String)>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> showIncomingMessageNotification({
    required String senderDisplayName,
    required String conversationId,
  }) async {
    shown.add((senderDisplayName, conversationId));
  }

  @override
  Future<void> cancelAll() async {
    shown.clear();
  }
}
