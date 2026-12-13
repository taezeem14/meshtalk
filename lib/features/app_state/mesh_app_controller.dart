import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meshtalk/core/core.dart';
import 'package:meshtalk/data/data.dart';
import 'package:meshtalk/transport/transport.dart';

/// Immutable snapshot of live MeshTalk application state exposed to the UI.
@immutable
final class MeshAppState {
  const MeshAppState({
    this.isInitialized = false,
    this.onboardingCompleted = false,
    this.identity,
    this.contacts = const <ContactRecord>[],
    this.messagesByContact = const <String, List<MessageRecord>>{},
    this.settings = const AppSettingsRecord(),
    this.themeMode = ThemeMode.dark,
    this.transportHealth = TransportHealth.stopped,
    this.connectedPeerIds = const <String>[],
    this.discoveredPeers = const <String, String?>{},
    this.relayQueueCount = 0,
    this.relayStorageBytes = 0,
    this.envelopesRelayed = 0,
    this.envelopesDelivered = 0,
    this.autoStartOnBoot = false,
    this.isLocked = false,
    this.effectiveDutyCycle,
    this.lastError,
  });

  final bool isInitialized;
  final bool onboardingCompleted;
  final LocalIdentityRecord? identity;
  final List<ContactRecord> contacts;
  final Map<String, List<MessageRecord>> messagesByContact;
  final AppSettingsRecord settings;
  final ThemeMode themeMode;
  final TransportHealth transportHealth;
  final List<String> connectedPeerIds;
  final Map<String, String?> discoveredPeers;
  final int relayQueueCount;
  final int relayStorageBytes;
  final int envelopesRelayed;
  final int envelopesDelivered;
  final bool autoStartOnBoot;
  final bool isLocked;
  final DiscoveryDutyCycle? effectiveDutyCycle;
  final String? lastError;

  bool get hasIdentity => identity != null;

  Locale get effectiveLocale {
    final code = settings.localeCode;
    if (code == null || code.isEmpty) {
      return const Locale('en');
    }
    return Locale(code);
  }

  MeshAppState copyWith({
    bool? isInitialized,
    bool? onboardingCompleted,
    LocalIdentityRecord? identity,
    bool clearIdentity = false,
    List<ContactRecord>? contacts,
    Map<String, List<MessageRecord>>? messagesByContact,
    AppSettingsRecord? settings,
    ThemeMode? themeMode,
    TransportHealth? transportHealth,
    List<String>? connectedPeerIds,
    Map<String, String?>? discoveredPeers,
    int? relayQueueCount,
    int? relayStorageBytes,
    int? envelopesRelayed,
    int? envelopesDelivered,
    bool? autoStartOnBoot,
    bool? isLocked,
    DiscoveryDutyCycle? effectiveDutyCycle,
    String? lastError,
    bool clearError = false,
  }) {
    return MeshAppState(
      isInitialized: isInitialized ?? this.isInitialized,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      identity: clearIdentity ? null : (identity ?? this.identity),
      contacts: contacts ?? this.contacts,
      messagesByContact: messagesByContact ?? this.messagesByContact,
      settings: settings ?? this.settings,
      themeMode: themeMode ?? this.themeMode,
      transportHealth: transportHealth ?? this.transportHealth,
      connectedPeerIds: connectedPeerIds ?? this.connectedPeerIds,
      discoveredPeers: discoveredPeers ?? this.discoveredPeers,
      relayQueueCount: relayQueueCount ?? this.relayQueueCount,
      relayStorageBytes: relayStorageBytes ?? this.relayStorageBytes,
      envelopesRelayed: envelopesRelayed ?? this.envelopesRelayed,
      envelopesDelivered: envelopesDelivered ?? this.envelopesDelivered,
      autoStartOnBoot: autoStartOnBoot ?? this.autoStartOnBoot,
      isLocked: isLocked ?? this.isLocked,
      effectiveDutyCycle: effectiveDutyCycle ?? this.effectiveDutyCycle,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Dependency container injected into [MeshAppController] (real Android/Drift
/// in production, pure in-memory fakes in widget/integration tests).
final class MeshAppDependencies {
  MeshAppDependencies({
    required this.crypto,
    required this.secureKeyStore,
    required this.transport,
    required this.permissionBridge,
    required this.identityRepo,
    required this.contactRepo,
    required this.messageRepo,
    required this.relayStore,
    required this.dedupStore,
    required this.peerStatsRepo,
    required this.settingsRepo,
    required this.notifications,
    required this.clock,
    required this.logger,
    AppLockService? appLockService,
    this.extraWipeHook,
    this.expiryCleanupInterval = const Duration(minutes: 5),
  }) : appLockService = appLockService ?? LocalAuthAppLockService();

  final CryptoService crypto;
  final SecureKeyStore secureKeyStore;
  final MeshTransport transport;
  final AndroidPermissionBridge permissionBridge;
  final IdentityRepository identityRepo;
  final ContactRepository contactRepo;
  final MessageRepository messageRepo;
  final RelayStore relayStore;
  final DedupStore dedupStore;
  final PeerStatsRepository peerStatsRepo;
  final SettingsRepository settingsRepo;
  final LocalNotificationService notifications;
  final AppLockService appLockService;
  final MeshClock clock;
  final RedactedLogger logger;
  final Future<void> Function()? extraWipeHook;
  final Duration expiryCleanupInterval;
}

/// Central reactive application controller coordinating identity, contacts,
/// E2EE chat, MeshRouter lifecycle, periodic expiry cleanup, backups, and wipe.
final class MeshAppController extends ChangeNotifier {
  MeshAppController(this.deps)
    : _envelopeCrypto = EnvelopeCrypto(deps.crypto),
      _exportService = UserDataExportService(
        identityRepo: deps.identityRepo,
        contactRepo: deps.contactRepo,
        messageRepo: deps.messageRepo,
        settingsRepo: deps.settingsRepo,
      ),
      _wipeService = FullWipeService(
        secureKeyStore: deps.secureKeyStore,
        identityRepo: deps.identityRepo,
        contactRepo: deps.contactRepo,
        messageRepo: deps.messageRepo,
        relayStore: deps.relayStore,
        dedupStore: deps.dedupStore,
        peerStatsRepo: deps.peerStatsRepo,
        settingsRepo: deps.settingsRepo,
        logger: deps.logger,
        notifications: deps.notifications,
        extraWipeHook: deps.extraWipeHook,
      );

  final MeshAppDependencies deps;
  final EnvelopeCrypto _envelopeCrypto;
  final UserDataExportService _exportService;
  final FullWipeService _wipeService;
  final AdaptivePowerPolicy _powerPolicy = const AdaptivePowerPolicy();

  MeshAppState _state = const MeshAppState();
  MeshAppState get state => _state;

  MeshRouter? _router;
  MeshRouter? get router => _router;

  IdentityKeyBundle? _activeKeyBundle;
  Timer? _expiryTimer;
  StreamSubscription<DeliveredMessage>? _deliveredSub;
  StreamSubscription<VerifiedDeliveryReceipt>? _receiptSub;
  StreamSubscription<(String, MessageDeliveryStatus)>? _statusSub;
  StreamSubscription<TransportEvent>? _transportSub;
  int _localMsgCounter = 0;
  bool _isAppForeground = true;
  PowerMode? _lastAppliedPowerMode;
  bool _disposed = false;

  void _emit(MeshAppState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  /// Loads saved identity, contacts, messages, and settings on startup.
  Future<void> initialize() async {
    await deps.notifications.initialize();
    final settings = await deps.settingsRepo.load();
    final identity = await deps.identityRepo.getIdentity();
    final contacts = await deps.contactRepo.getAll();
    final messagesMap = <String, List<MessageRecord>>{};
    for (final c in contacts) {
      messagesMap[c.id] = await deps.messageRepo.getByConversation(c.id);
    }

    if (identity != null) {
      final keyRes = await deps.secureKeyStore.loadIdentity();
      _activeKeyBundle = keyRes.valueOrNull;
    }

    _emit(
      _state.copyWith(
        isInitialized: true,
        onboardingCompleted: identity != null,
        identity: identity,
        contacts: contacts,
        messagesByContact: messagesMap,
        settings: settings,
        isLocked: settings.appLockEnabled && identity != null,
      ),
    );

    if (_activeKeyBundle != null) {
      await _startRouter(_activeKeyBundle!);
    }

    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(
      deps.expiryCleanupInterval,
      (_) => unawaited(runExpiryCleanup()),
    );
  }

  void completeOnboarding() {
    _emit(_state.copyWith(onboardingCompleted: true));
  }

  /// Generates a brand-new Ed25519 + X25519 identity stored in SecureKeyStore.
  Future<Result<LocalIdentityRecord, Failure>> createIdentity(
    String displayName,
  ) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty || trimmed.length > 64) {
      return const Err<LocalIdentityRecord, Failure>(
        ValidationFailure(
          message: 'Display name must be between 1 and 64 characters.',
        ),
      );
    }

    final bundleRes = await deps.secureKeyStore.loadOrCreateIdentity(
      deps.crypto,
    );
    if (bundleRes case Err<IdentityKeyBundle, Failure>(:final failure)) {
      _emit(_state.copyWith(lastError: failure.message));
      return Err<LocalIdentityRecord, Failure>(failure);
    }
    final bundle = bundleRes.valueOrNull!;
    _activeKeyBundle = bundle;

    final record = LocalIdentityRecord(
      signingPublicKey: bundle.signing.publicKey,
      encryptionPublicKey: bundle.encryption.publicKey,
      displayName: trimmed,
      createdAtEpochMs: deps.clock.nowEpochMs(),
    );
    await deps.identityRepo.saveIdentity(record);
    final updatedSettings = _state.settings.copyWith(displayName: trimmed);
    await deps.settingsRepo.save(updatedSettings);

    _emit(
      _state.copyWith(
        onboardingCompleted: true,
        identity: record,
        settings: updatedSettings,
        clearError: true,
      ),
    );
    await _startRouter(bundle);
    return Ok<LocalIdentityRecord, Failure>(record);
  }

  /// Returns our shareable QR contact URI (`meshtalk://v1/contact?...`).
  String? buildMyQrUri() {
    final id = _state.identity;
    if (id == null) return null;
    return QrContactPayload(
      signingPublicKey: id.signingPublicKey,
      encryptionPublicKey: id.encryptionPublicKey,
      displayName: id.displayName,
    ).toUri();
  }

  /// Adds a contact parsed from a scanned or pasted MeshTalk QR URI.
  Future<Result<ContactRecord, Failure>> addContactFromQrUri(
    String rawUri,
  ) async {
    final parsed = QrContactPayload.parseUri(rawUri);
    if (parsed case Err<QrContactPayload, ValidationFailure>(:final failure)) {
      return Err<ContactRecord, Failure>(failure);
    }
    final payload = parsed.valueOrNull!;
    final contactId = _bytesToHex(payload.signingPublicKey).substring(0, 16);

    final record = ContactRecord(
      id: contactId,
      signingPublicKey: payload.signingPublicKey,
      encryptionPublicKey: payload.encryptionPublicKey,
      displayName: payload.displayName,
      verified: false,
      receiptsEnabled: _state.settings.receiptsEnabledByDefault,
      createdAtEpochMs: deps.clock.nowEpochMs(),
    );
    await deps.contactRepo.upsert(record);
    await _refreshContactsAndMessages();
    deps.logger.info('Contacts', 'Added contact ${record.displayName}');
    return Ok<ContactRecord, Failure>(record);
  }

  /// Computes the 60-digit symmetric safety number for [contact].
  String safetyNumberFor(ContactRecord contact) {
    final myIdentity = _state.identity;
    if (myIdentity == null) return '';
    return deps.crypto.computeSafetyNumber(
      localIdentityKey: myIdentity.signingPublicKey,
      remoteIdentityKey: contact.signingPublicKey,
    );
  }

  Future<void> setContactVerified(
    String contactId, {
    required bool verified,
  }) async {
    await deps.contactRepo.setVerified(contactId, verified: verified);
    await _refreshContactsAndMessages();
  }

  Future<void> setContactReceiptsEnabled(
    String contactId, {
    required bool enabled,
  }) async {
    await deps.contactRepo.setReceiptsEnabled(contactId, enabled: enabled);
    await _refreshContactsAndMessages();
  }

  /// Encrypts, signs, persists, and queues a text message to [contactId].
  Future<Result<MessageRecord, Failure>> sendMessageToContact({
    required String contactId,
    required String text,
    String? replyToMsgIdHex,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const Err<MessageRecord, Failure>(
        ValidationFailure(message: 'Message cannot be empty.'),
      );
    }
    final activeRouter = _router;
    final myIdentity = _state.identity;
    if (activeRouter == null || myIdentity == null) {
      return const Err<MessageRecord, Failure>(
        UnexpectedFailure(message: 'Mesh identity is not ready yet.'),
      );
    }

    final contact = await deps.contactRepo.findById(contactId);
    if (contact == null) {
      return const Err<MessageRecord, Failure>(
        ValidationFailure(message: 'Contact not found.'),
      );
    }

    final ttlMs = Duration(
      hours: _state.settings.defaultExpiryHours,
    ).inMilliseconds;
    final envRes = await activeRouter.sendTextMessage(
      recipientX25519PublicKey: contact.encryptionPublicKey,
      text: trimmed,
      replyToMsgId: replyToMsgIdHex == null
          ? null
          : _hexToBytes(replyToMsgIdHex),
      ttlMs: ttlMs,
      maxHops: _state.settings.defaultHopLimit,
    );
    if (envRes case Err<Envelope, Failure>(:final failure)) {
      _emit(_state.copyWith(lastError: failure.message));
      return Err<MessageRecord, Failure>(failure);
    }
    final env = envRes.valueOrNull!;
    final msgRecord = MessageRecord(
      id: 'local-${++_localMsgCounter}-${env.msgIdHex.substring(0, 8)}',
      conversationId: contact.id,
      msgIdHex: env.msgIdHex,
      senderPublicKeyHex: _bytesToHex(myIdentity.signingPublicKey),
      isOutgoing: true,
      body: trimmed,
      replyToMsgIdHex: replyToMsgIdHex,
      status:
          activeRouter.statusOf(env.msgIdHex) ?? MessageDeliveryStatus.queued,
      createdAtEpochMs: env.createdAtMs,
      expiresAtEpochMs: env.expiresAtMs,
    );
    await deps.messageRepo.insert(msgRecord);
    await _refreshContactsAndMessages();
    await refreshMeshMetrics();
    return Ok<MessageRecord, Failure>(msgRecord);
  }

  Future<void> updateSettings(AppSettingsRecord next) async {
    final previous = _state.settings;
    await deps.settingsRepo.save(next);
    if (next.displayName != previous.displayName &&
        next.displayName.trim().isNotEmpty) {
      await deps.identityRepo.updateDisplayName(next.displayName.trim());
    }
    final refreshedIdentity = await deps.identityRepo.getIdentity();
    _emit(
      _state.copyWith(
        settings: next,
        identity: refreshedIdentity ?? _state.identity,
      ),
    );
    if (next.featureFlags != previous.featureFlags &&
        _activeKeyBundle != null) {
      await _startRouter(_activeKeyBundle!);
    } else {
      await _applyAdaptivePowerMode(
        force: next.powerMode != previous.powerMode,
      );
    }
  }

  /// Updates app foreground/background state so [AdaptivePowerPolicy] can
  /// boost discovery while the user has pending outgoing messages and scale
  /// back cleanly in the background. When App Lock is enabled, moving to the
  /// background immediately locks the session.
  Future<void> setAppForeground({required bool isForeground}) async {
    if (_isAppForeground == isForeground) return;
    _isAppForeground = isForeground;
    if (!isForeground && _state.settings.appLockEnabled && _state.hasIdentity) {
      _emit(_state.copyWith(isLocked: true));
    }
    await _applyAdaptivePowerMode();
    if (isForeground && _activeKeyBundle != null) {
      if (_router == null || deps.transport.health != TransportHealth.running) {
        await _startRouter(_activeKeyBundle!);
      } else if (_state.connectedPeerIds.isEmpty) {
        final t = deps.transport;
        if (t is AndroidNearbyTransport) {
          await t.forceRediscover();
        }
      }
    }
  }

  /// Prompts biometric or device PIN authentication via [AppLockService] and
  /// unlocks the UI session on success.
  Future<bool> unlockApp({
    String localizedReason = 'Unlock MeshTalk to view encrypted messages.',
  }) async {
    if (!_state.isLocked) return true;
    final authenticated = await deps.appLockService.authenticate(
      localizedReason: localizedReason,
    );
    if (authenticated) {
      _emit(_state.copyWith(isLocked: false));
    }
    return authenticated;
  }

  /// Locks the app immediately if an identity exists.
  void lockAppNow() {
    if (_state.hasIdentity && !_state.isLocked) {
      _emit(_state.copyWith(isLocked: true));
    }
  }

  Future<void> _applyAdaptivePowerMode({bool force = false}) async {
    final pendingOwn = _countPendingOwnMessages();
    final cycle = _powerPolicy.resolve(
      userPreference: _state.settings.powerMode,
      isAppForeground: _isAppForeground,
      pendingOwnMessages: pendingOwn,
      connectedPeerCount: _state.connectedPeerIds.length,
    );
    final changed = force || _lastAppliedPowerMode != cycle.effectivePowerMode;
    if (changed && _router != null) {
      _lastAppliedPowerMode = cycle.effectivePowerMode;
      await deps.transport.setPowerMode(cycle.effectivePowerMode);
    }
    if (_state.effectiveDutyCycle != cycle) {
      _emit(_state.copyWith(effectiveDutyCycle: cycle));
    }
  }

  int _countPendingOwnMessages() {
    var count = 0;
    for (final list in _state.messagesByContact.values) {
      for (final m in list) {
        if (m.isOutgoing &&
            (m.status == MessageDeliveryStatus.queued ||
                m.status == MessageDeliveryStatus.relayed)) {
          count++;
        }
      }
    }
    return count;
  }

  void setThemeMode(ThemeMode mode) {
    _emit(_state.copyWith(themeMode: mode));
  }

  Future<void> setAutoStartOnBoot({required bool enabled}) async {
    await deps.permissionBridge.setAutoStartOnBoot(enabled: enabled);
    _emit(_state.copyWith(autoStartOnBoot: enabled));
  }

  Future<void> syncNow() async {
    final bundle = _activeKeyBundle;
    if (bundle != null &&
        (_router == null || deps.transport.health != TransportHealth.running)) {
      await _startRouter(bundle);
      return;
    }
    final t = deps.transport;
    if (t is AndroidNearbyTransport) {
      await t.forceRediscover();
    }
    await _router?.syncConnectedPeers();
    await refreshMeshMetrics();
  }

  Future<int> runExpiryCleanup() async {
    final nowMs = deps.clock.nowEpochMs();
    final purged =
        await (_router?.purgeExpired() ?? deps.relayStore.purgeExpired(nowMs));
    await deps.messageRepo.markExpiredBefore(nowMs);
    await _refreshContactsAndMessages();
    await refreshMeshMetrics();
    return purged;
  }

  Future<void> refreshMeshMetrics() async {
    final count = await deps.relayStore.count();
    final bytes = await deps.relayStore.totalBytes();
    final r = _router;
    final connected =
        r?.connectedPeers.toList(growable: false) ?? const <String>[];
    final discovered = r?.discoveredPeers ?? const <String, String?>{};
    final cycle = _powerPolicy.resolve(
      userPreference: _state.settings.powerMode,
      isAppForeground: _isAppForeground,
      pendingOwnMessages: _countPendingOwnMessages(),
      connectedPeerCount: connected.length,
    );
    _emit(
      _state.copyWith(
        transportHealth: deps.transport.health,
        connectedPeerIds: connected,
        discoveredPeers: discovered,
        relayQueueCount: count,
        relayStorageBytes: bytes,
        envelopesRelayed: r?.metrics.envelopesStoredForRelay ?? 0,
        envelopesDelivered: r?.metrics.envelopesDelivered ?? 0,
        effectiveDutyCycle: cycle,
      ),
    );
    if (_router != null && _lastAppliedPowerMode != cycle.effectivePowerMode) {
      _lastAppliedPowerMode = cycle.effectivePowerMode;
      await deps.transport.setPowerMode(cycle.effectivePowerMode);
    }
  }

  /// Creates a passphrase-encrypted binary backup of the user's identity.
  Future<Result<Uint8List, Failure>> exportEncryptedIdentityBackup(
    String passphrase,
  ) async {
    final bundle = _activeKeyBundle;
    final id = _state.identity;
    if (bundle == null || id == null) {
      return const Err<Uint8List, Failure>(
        ValidationFailure(message: 'No local identity to back up.'),
      );
    }
    final encRes = await _envelopeCrypto.encryptIdentityBackup(
      identity: bundle,
      displayName: id.displayName,
      passphrase: passphrase,
    );
    if (encRes case Err<EncryptedBackupBlob, Failure>(:final failure)) {
      return Err<Uint8List, Failure>(failure);
    }
    return Ok<Uint8List, Failure>(
      _envelopeCrypto.encodeBackupBlob(encRes.valueOrNull!),
    );
  }

  /// Restores an identity from a passphrase-encrypted backup blob.
  Future<Result<LocalIdentityRecord, Failure>> restoreEncryptedIdentityBackup({
    required Uint8List bytes,
    required String passphrase,
  }) async {
    final blobRes = _envelopeCrypto.decodeBackupBlob(bytes);
    if (blobRes case Err<EncryptedBackupBlob, ProtocolFailure>(
      :final failure,
    )) {
      return Err<LocalIdentityRecord, Failure>(failure);
    }
    final decRes = await _envelopeCrypto.decryptIdentityBackup(
      blob: blobRes.valueOrNull!,
      passphrase: passphrase,
    );
    if (decRes case Err<RestoredIdentityBackup, Failure>(:final failure)) {
      return Err<LocalIdentityRecord, Failure>(failure);
    }
    final restored = decRes.valueOrNull!;
    final saveRes = await deps.secureKeyStore.saveIdentity(restored.identity);
    if (saveRes case Err<void, StorageFailure>(:final failure)) {
      return Err<LocalIdentityRecord, Failure>(failure);
    }
    _activeKeyBundle = restored.identity;
    final record = LocalIdentityRecord(
      signingPublicKey: restored.identity.signing.publicKey,
      encryptionPublicKey: restored.identity.encryption.publicKey,
      displayName: restored.displayName,
      createdAtEpochMs: deps.clock.nowEpochMs(),
    );
    await deps.identityRepo.saveIdentity(record);
    _emit(_state.copyWith(onboardingCompleted: true, identity: record));
    await _startRouter(restored.identity);
    return Ok<LocalIdentityRecord, Failure>(record);
  }

  /// Exports ONLY user-owned data (never relay blobs, never private keys).
  Future<String> exportUserDataJson() => _exportService.exportUserDataJson();

  /// Confirmed Panic Wipe: stops transport, destroys all keys, wipes DB & logs.
  Future<Result<void, Failure>> panicWipe() async {
    await _stopRouter();
    _activeKeyBundle = null;
    final res = await _wipeService.wipeEverything();
    _emit(
      const MeshAppState(
        isInitialized: true,
      ),
    );
    return res;
  }

  Future<void> _startRouter(IdentityKeyBundle bundle) async {
    await _stopRouter();
    final router = MeshRouter(
      identity: bundle,
      transport: deps.transport,
      crypto: deps.crypto,
      clock: deps.clock,
      dedupStore: deps.dedupStore,
      relayStore: deps.relayStore,
      peerStatsRepo: deps.peerStatsRepo,
      logger: deps.logger,
      featureFlags: _state.settings.featureFlags,
      defaultMaxHops: _state.settings.defaultHopLimit,
      defaultTtlMs: Duration(
        hours: _state.settings.defaultExpiryHours,
      ).inMilliseconds,
      isKnownContact: (edPub) async =>
          (await deps.contactRepo.findBySigningPublicKey(edPub)) != null,
      resolveReceiptTarget: (edPub) async {
        final c = await deps.contactRepo.findBySigningPublicKey(edPub);
        if (c == null || !c.receiptsEnabled) return null;
        return c.encryptionPublicKey;
      },
    );
    _router = router;

    _deliveredSub = router.deliveredMessages.listen(_onDeliveredMessage);
    _receiptSub = router.deliveryReceipts.listen(_onReceiptReceived);
    _statusSub = router.deliveryStatusChanges.listen(_onStatusChanged);
    _transportSub = deps.transport.events.listen((_) {
      unawaited(refreshMeshMetrics());
    });

    final initialCycle = _powerPolicy.resolve(
      userPreference: _state.settings.powerMode,
      isAppForeground: _isAppForeground,
      pendingOwnMessages: _countPendingOwnMessages(),
      connectedPeerCount: 0,
    );
    _lastAppliedPowerMode = initialCycle.effectivePowerMode;
    final startRes = await router.start(
      powerMode: initialCycle.effectivePowerMode,
    );
    if (startRes case Err<void, Failure>(:final failure)) {
      _emit(
        _state.copyWith(
          transportHealth: deps.transport.health,
          lastError: failure.message,
        ),
      );
    } else {
      await refreshMeshMetrics();
    }
  }

  Future<void> _stopRouter() async {
    await _deliveredSub?.cancel();
    await _receiptSub?.cancel();
    await _statusSub?.cancel();
    await _transportSub?.cancel();
    _deliveredSub = null;
    _receiptSub = null;
    _statusSub = null;
    _transportSub = null;
    await _router?.dispose();
    _router = null;
  }

  Future<void> _onDeliveredMessage(DeliveredMessage msg) async {
    final senderHex = _bytesToHex(msg.senderEd25519PublicKey);
    var contact = await deps.contactRepo.findBySigningPublicKey(
      msg.senderEd25519PublicKey,
    );
    if (contact == null) {
      // Unknown sender: quarantine with explicit unverified label per Section 5.1.
      final id = senderHex.substring(0, 16);
      contact = ContactRecord(
        id: id,
        signingPublicKey: msg.senderEd25519PublicKey,
        encryptionPublicKey: Uint8List(32),
        displayName: 'Unknown ($id)',
        verified: false,
        receiptsEnabled: false,
        createdAtEpochMs: deps.clock.nowEpochMs(),
      );
      await deps.contactRepo.upsert(contact);
    }

    final record = MessageRecord(
      id: 'in-${msg.msgIdHex.substring(0, 12)}',
      conversationId: contact.id,
      msgIdHex: msg.msgIdHex,
      senderPublicKeyHex: senderHex,
      isOutgoing: false,
      body: msg.body,
      replyToMsgIdHex: msg.replyToMsgId == null
          ? null
          : _bytesToHex(msg.replyToMsgId!),
      status: MessageDeliveryStatus.delivered,
      createdAtEpochMs: msg.createdAtMs,
      expiresAtEpochMs: msg.expiresAtMs,
      deliveredAtEpochMs: deps.clock.nowEpochMs(),
    );
    await deps.messageRepo.insert(record);
    await deps.notifications.showIncomingMessageNotification(
      senderDisplayName: contact.displayName,
      conversationId: contact.id,
    );
    await _refreshContactsAndMessages();
    await refreshMeshMetrics();
  }

  Future<void> _onReceiptReceived(VerifiedDeliveryReceipt receipt) async {
    await deps.messageRepo.updateStatus(
      receipt.ackedMsgIdHex,
      MessageDeliveryStatus.delivered,
      deliveredAtEpochMs: receipt.receivedAtEpochMs,
    );
    await _refreshContactsAndMessages();
    await refreshMeshMetrics();
  }

  Future<void> _onStatusChanged((String, MessageDeliveryStatus) change) async {
    final (msgIdHex, status) = change;
    await deps.messageRepo.updateStatus(msgIdHex, status);
    await _refreshContactsAndMessages();
  }

  Future<void> _refreshContactsAndMessages() async {
    final contacts = await deps.contactRepo.getAll();
    final map = <String, List<MessageRecord>>{};
    for (final c in contacts) {
      map[c.id] = await deps.messageRepo.getByConversation(c.id);
    }
    _emit(_state.copyWith(contacts: contacts, messagesByContact: map));
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    unawaited(_stopRouter());
    super.dispose();
  }

  static String _bytesToHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List? _hexToBytes(String hex) {
    if (hex.length.isOdd) return null;
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      final b = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      if (b == null) return null;
      out[i] = b;
    }
    return out;
  }
}

/// Root Riverpod provider holding the active [MeshAppController].
/// Overridden in `main.dart` (production) and in widget tests (in-memory fakes).
final meshControllerProvider = Provider<MeshAppController>(
  (ref) => throw UnimplementedError(
    'meshControllerProvider must be overridden at ProviderScope root.',
  ),
);
