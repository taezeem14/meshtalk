import 'dart:convert';
import 'dart:typed_data';

import 'package:meshtalk/core/interfaces/dedup_store.dart';
import 'package:meshtalk/core/interfaces/mesh_transport.dart';
import 'package:meshtalk/core/interfaces/repositories.dart';
import 'package:meshtalk/core/utils/feature_flags.dart';
import 'package:meshtalk/core/utils/redacted_logger.dart';
import 'package:meshtalk/core/utils/result.dart';
import 'package:meshtalk/data/notifications/local_notification_service.dart';
import 'package:meshtalk/data/security/secure_key_store.dart';

/// Exports and imports ONLY the device owner's data (`identity` public info,
/// `contacts`, `messages`, and `settings`).
///
/// HARD PRIVACY INVARIANT (Section 8):
/// - NEVER exports third-party `relay_envelopes` blobs.
/// - NEVER exports private keys (use `EnvelopeCrypto.encryptIdentityBackup`
///   for passphrase-encrypted key backup).
final class UserDataExportService {
  UserDataExportService({
    required this.identityRepo,
    required this.contactRepo,
    required this.messageRepo,
    required this.settingsRepo,
  });

  final IdentityRepository identityRepo;
  final ContactRepository contactRepo;
  final MessageRepository messageRepo;
  final SettingsRepository settingsRepo;

  Future<String> exportUserDataJson() async {
    final identity = await identityRepo.getIdentity();
    final contacts = await contactRepo.getAll();
    final settings = await settingsRepo.load();

    final allMessages = <Map<String, Object?>>[];
    for (final c in contacts) {
      final msgs = await messageRepo.getByConversation(c.id);
      for (final m in msgs) {
        allMessages.add(<String, Object?>{
          'id': m.id,
          'conversationId': m.conversationId,
          'msgIdHex': m.msgIdHex,
          'senderPublicKeyHex': m.senderPublicKeyHex,
          'isOutgoing': m.isOutgoing,
          'body': m.body,
          'replyToMsgIdHex': m.replyToMsgIdHex,
          'status': m.status.name,
          'createdAtEpochMs': m.createdAtEpochMs,
          'expiresAtEpochMs': m.expiresAtEpochMs,
          'deliveredAtEpochMs': m.deliveredAtEpochMs,
        });
      }
    }

    final payload = <String, Object?>{
      'formatVersion': 1,
      'includesPrivateKeys': false,
      'includesRelayBlobs': false,
      'identity': identity == null
          ? null
          : <String, Object?>{
              'displayName': identity.displayName,
              'signingPublicKeyHex': _toHex(identity.signingPublicKey),
              'encryptionPublicKeyHex': _toHex(identity.encryptionPublicKey),
              'createdAtEpochMs': identity.createdAtEpochMs,
            },
      'contacts': contacts
          .map(
            (c) => <String, Object?>{
              'id': c.id,
              'displayName': c.displayName,
              'signingPublicKeyHex': _toHex(c.signingPublicKey),
              'encryptionPublicKeyHex': _toHex(c.encryptionPublicKey),
              'verified': c.verified,
              'receiptsEnabled': c.receiptsEnabled,
              'createdAtEpochMs': c.createdAtEpochMs,
            },
          )
          .toList(growable: false),
      'messages': allMessages,
      'settings': <String, Object?>{
        'displayName': settings.displayName,
        'defaultExpiryHours': settings.defaultExpiryHours,
        'defaultHopLimit': settings.defaultHopLimit,
        'relayStorageCapBytes': settings.relayStorageCapBytes,
        'relayMaxEnvelopes': settings.relayMaxEnvelopes,
        'powerMode': settings.powerMode.name,
        'receiptsEnabledByDefault': settings.receiptsEnabledByDefault,
        'appLockEnabled': settings.appLockEnabled,
        'localeCode': settings.localeCode,
        'featureFlags': settings.featureFlags.toMap(),
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<Result<int, ValidationFailure>> importUserDataJson(
    String rawJson,
  ) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      return const Err<int, ValidationFailure>(
        ValidationFailure(
          code: 'INVALID_EXPORT_JSON',
          message: 'Export file is not valid JSON.',
        ),
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['formatVersion'] != 1) {
      return const Err<int, ValidationFailure>(
        ValidationFailure(
          code: 'UNSUPPORTED_EXPORT_VERSION',
          message: 'Unsupported or corrupted MeshTalk export format.',
        ),
      );
    }

    var importedCount = 0;
    final rawContacts = decoded['contacts'];
    if (rawContacts is List) {
      for (final item in rawContacts.whereType<Map<String, dynamic>>()) {
        final sigPub = _fromHex(item['signingPublicKeyHex'] as String?);
        final encPub = _fromHex(item['encryptionPublicKeyHex'] as String?);
        final id = item['id'] as String?;
        final name = item['displayName'] as String?;
        if (sigPub == null || encPub == null || id == null || name == null) {
          continue;
        }
        await contactRepo.upsert(
          ContactRecord(
            id: id,
            signingPublicKey: sigPub,
            encryptionPublicKey: encPub,
            displayName: name,
            verified: item['verified'] == true,
            receiptsEnabled: item['receiptsEnabled'] != false,
            createdAtEpochMs: (item['createdAtEpochMs'] as int?) ?? 0,
          ),
        );
        importedCount++;
      }
    }

    final rawMessages = decoded['messages'];
    if (rawMessages is List) {
      for (final item in rawMessages.whereType<Map<String, dynamic>>()) {
        final id = item['id'] as String?;
        final convId = item['conversationId'] as String?;
        final msgIdHex = item['msgIdHex'] as String?;
        final senderHex = item['senderPublicKeyHex'] as String?;
        final body = item['body'] as String?;
        if (id == null ||
            convId == null ||
            msgIdHex == null ||
            senderHex == null ||
            body == null) {
          continue;
        }
        final statusName = item['status'] as String?;
        final status = MessageDeliveryStatus.values.firstWhere(
          (s) => s.name == statusName,
          orElse: () => MessageDeliveryStatus.queued,
        );
        await messageRepo.insert(
          MessageRecord(
            id: id,
            conversationId: convId,
            msgIdHex: msgIdHex,
            senderPublicKeyHex: senderHex,
            isOutgoing: item['isOutgoing'] == true,
            body: body,
            replyToMsgIdHex: item['replyToMsgIdHex'] as String?,
            status: status,
            createdAtEpochMs: (item['createdAtEpochMs'] as int?) ?? 0,
            expiresAtEpochMs: (item['expiresAtEpochMs'] as int?) ?? 0,
            deliveredAtEpochMs: item['deliveredAtEpochMs'] as int?,
          ),
        );
        importedCount++;
      }
    }

    final rawSettings = decoded['settings'];
    if (rawSettings is Map<String, dynamic>) {
      final modeName = rawSettings['powerMode'] as String?;
      final mode = PowerMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => PowerMode.balanced,
      );
      final flagsRaw = rawSettings['featureFlags'];
      final flags = flagsRaw is Map<String, dynamic>
          ? FeatureFlags.fromMap(flagsRaw)
          : FeatureFlags.defaults;
      await settingsRepo.save(
        AppSettingsRecord(
          displayName: (rawSettings['displayName'] as String?) ?? '',
          defaultExpiryHours:
              (rawSettings['defaultExpiryHours'] as int?) ??
              AppSettingsRecord.defaultExpiryHoursValue,
          defaultHopLimit:
              (rawSettings['defaultHopLimit'] as int?) ??
              AppSettingsRecord.defaultHopLimitValue,
          relayStorageCapBytes:
              (rawSettings['relayStorageCapBytes'] as int?) ??
              AppSettingsRecord.defaultRelayStorageCapBytes,
          relayMaxEnvelopes:
              (rawSettings['relayMaxEnvelopes'] as int?) ??
              AppSettingsRecord.defaultRelayMaxEnvelopes,
          powerMode: mode,
          receiptsEnabledByDefault:
              rawSettings['receiptsEnabledByDefault'] != false,
          appLockEnabled: rawSettings['appLockEnabled'] == true,
          localeCode: rawSettings['localeCode'] as String?,
          featureFlags: flags,
        ),
      );
    }

    return Ok<int, ValidationFailure>(importedCount);
  }

  static String _toHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List? _fromHex(String? hex) {
    if (hex == null || hex.isEmpty || hex.length.isOdd) return null;
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      final b = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      if (b == null) return null;
      out[i] = b;
    }
    return out;
  }
}

/// Panic Wipe service: destroys keys in [SecureKeyStore], wipes all database
/// tables/repositories, clears redacted diagnostic logs, and cancels
/// notifications so nothing sensitive remains on device.
final class FullWipeService {
  FullWipeService({
    required this.secureKeyStore,
    required this.identityRepo,
    required this.contactRepo,
    required this.messageRepo,
    required this.relayStore,
    required this.dedupStore,
    required this.peerStatsRepo,
    required this.settingsRepo,
    required this.logger,
    required this.notifications,
    this.extraWipeHook,
  });

  final SecureKeyStore secureKeyStore;
  final IdentityRepository identityRepo;
  final ContactRepository contactRepo;
  final MessageRepository messageRepo;
  final RelayStore relayStore;
  final DedupStore dedupStore;
  final PeerStatsRepository peerStatsRepo;
  final SettingsRepository settingsRepo;
  final RedactedLogger logger;
  final LocalNotificationService notifications;
  final Future<void> Function()? extraWipeHook;

  Future<Result<void, Failure>> wipeEverything() async {
    final keyRes = await secureKeyStore.deleteAllKeys();
    await messageRepo.deleteAll();
    final contacts = await contactRepo.getAll();
    for (final c in contacts) {
      await contactRepo.deleteById(c.id);
    }
    await relayStore.clear();
    await dedupStore.purgeExpired(1 << 60);
    await peerStatsRepo.clear();
    await identityRepo.deleteIdentity();
    await settingsRepo.reset();
    await notifications.cancelAll();
    logger.clear();
    if (extraWipeHook != null) {
      await extraWipeHook!();
    }
    return keyRes;
  }
}
