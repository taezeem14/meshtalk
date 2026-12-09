// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mesh_database.dart';

// ignore_for_file: type=lint
class $IdentityTableTable extends IdentityTable
    with TableInfo<$IdentityTableTable, IdentityRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IdentityTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _signingPublicKeyHexMeta =
      const VerificationMeta('signingPublicKeyHex');
  @override
  late final GeneratedColumn<String> signingPublicKeyHex =
      GeneratedColumn<String>(
        'signing_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _encryptionPublicKeyHexMeta =
      const VerificationMeta('encryptionPublicKeyHex');
  @override
  late final GeneratedColumn<String> encryptionPublicKeyHex =
      GeneratedColumn<String>(
        'encryption_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _createdAtEpochMsMeta = const VerificationMeta(
    'createdAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> createdAtEpochMs = GeneratedColumn<int>(
    'created_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    signingPublicKeyHex,
    encryptionPublicKeyHex,
    createdAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'identity';
  @override
  VerificationContext validateIntegrity(
    Insertable<IdentityRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('signing_public_key_hex')) {
      context.handle(
        _signingPublicKeyHexMeta,
        signingPublicKeyHex.isAcceptableOrUnknown(
          data['signing_public_key_hex']!,
          _signingPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_signingPublicKeyHexMeta);
    }
    if (data.containsKey('encryption_public_key_hex')) {
      context.handle(
        _encryptionPublicKeyHexMeta,
        encryptionPublicKeyHex.isAcceptableOrUnknown(
          data['encryption_public_key_hex']!,
          _encryptionPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptionPublicKeyHexMeta);
    }
    if (data.containsKey('created_at_epoch_ms')) {
      context.handle(
        _createdAtEpochMsMeta,
        createdAtEpochMs.isAcceptableOrUnknown(
          data['created_at_epoch_ms']!,
          _createdAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtEpochMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IdentityRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IdentityRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      signingPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signing_public_key_hex'],
      )!,
      encryptionPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encryption_public_key_hex'],
      )!,
      createdAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_epoch_ms'],
      )!,
    );
  }

  @override
  $IdentityTableTable createAlias(String alias) {
    return $IdentityTableTable(attachedDatabase, alias);
  }
}

class IdentityRow extends DataClass implements Insertable<IdentityRow> {
  final int id;
  final String displayName;
  final String signingPublicKeyHex;
  final String encryptionPublicKeyHex;
  final int createdAtEpochMs;
  const IdentityRow({
    required this.id,
    required this.displayName,
    required this.signingPublicKeyHex,
    required this.encryptionPublicKeyHex,
    required this.createdAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['signing_public_key_hex'] = Variable<String>(signingPublicKeyHex);
    map['encryption_public_key_hex'] = Variable<String>(encryptionPublicKeyHex);
    map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs);
    return map;
  }

  IdentityTableCompanion toCompanion(bool nullToAbsent) {
    return IdentityTableCompanion(
      id: Value(id),
      displayName: Value(displayName),
      signingPublicKeyHex: Value(signingPublicKeyHex),
      encryptionPublicKeyHex: Value(encryptionPublicKeyHex),
      createdAtEpochMs: Value(createdAtEpochMs),
    );
  }

  factory IdentityRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IdentityRow(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      signingPublicKeyHex: serializer.fromJson<String>(
        json['signingPublicKeyHex'],
      ),
      encryptionPublicKeyHex: serializer.fromJson<String>(
        json['encryptionPublicKeyHex'],
      ),
      createdAtEpochMs: serializer.fromJson<int>(json['createdAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'signingPublicKeyHex': serializer.toJson<String>(signingPublicKeyHex),
      'encryptionPublicKeyHex': serializer.toJson<String>(
        encryptionPublicKeyHex,
      ),
      'createdAtEpochMs': serializer.toJson<int>(createdAtEpochMs),
    };
  }

  IdentityRow copyWith({
    int? id,
    String? displayName,
    String? signingPublicKeyHex,
    String? encryptionPublicKeyHex,
    int? createdAtEpochMs,
  }) => IdentityRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    signingPublicKeyHex: signingPublicKeyHex ?? this.signingPublicKeyHex,
    encryptionPublicKeyHex:
        encryptionPublicKeyHex ?? this.encryptionPublicKeyHex,
    createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
  );
  IdentityRow copyWithCompanion(IdentityTableCompanion data) {
    return IdentityRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      signingPublicKeyHex: data.signingPublicKeyHex.present
          ? data.signingPublicKeyHex.value
          : this.signingPublicKeyHex,
      encryptionPublicKeyHex: data.encryptionPublicKeyHex.present
          ? data.encryptionPublicKeyHex.value
          : this.encryptionPublicKeyHex,
      createdAtEpochMs: data.createdAtEpochMs.present
          ? data.createdAtEpochMs.value
          : this.createdAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IdentityRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('signingPublicKeyHex: $signingPublicKeyHex, ')
          ..write('encryptionPublicKeyHex: $encryptionPublicKeyHex, ')
          ..write('createdAtEpochMs: $createdAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    signingPublicKeyHex,
    encryptionPublicKeyHex,
    createdAtEpochMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IdentityRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.signingPublicKeyHex == this.signingPublicKeyHex &&
          other.encryptionPublicKeyHex == this.encryptionPublicKeyHex &&
          other.createdAtEpochMs == this.createdAtEpochMs);
}

class IdentityTableCompanion extends UpdateCompanion<IdentityRow> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String> signingPublicKeyHex;
  final Value<String> encryptionPublicKeyHex;
  final Value<int> createdAtEpochMs;
  const IdentityTableCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.signingPublicKeyHex = const Value.absent(),
    this.encryptionPublicKeyHex = const Value.absent(),
    this.createdAtEpochMs = const Value.absent(),
  });
  IdentityTableCompanion.insert({
    this.id = const Value.absent(),
    required String displayName,
    required String signingPublicKeyHex,
    required String encryptionPublicKeyHex,
    required int createdAtEpochMs,
  }) : displayName = Value(displayName),
       signingPublicKeyHex = Value(signingPublicKeyHex),
       encryptionPublicKeyHex = Value(encryptionPublicKeyHex),
       createdAtEpochMs = Value(createdAtEpochMs);
  static Insertable<IdentityRow> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? signingPublicKeyHex,
    Expression<String>? encryptionPublicKeyHex,
    Expression<int>? createdAtEpochMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (signingPublicKeyHex != null)
        'signing_public_key_hex': signingPublicKeyHex,
      if (encryptionPublicKeyHex != null)
        'encryption_public_key_hex': encryptionPublicKeyHex,
      if (createdAtEpochMs != null) 'created_at_epoch_ms': createdAtEpochMs,
    });
  }

  IdentityTableCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String>? signingPublicKeyHex,
    Value<String>? encryptionPublicKeyHex,
    Value<int>? createdAtEpochMs,
  }) {
    return IdentityTableCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      signingPublicKeyHex: signingPublicKeyHex ?? this.signingPublicKeyHex,
      encryptionPublicKeyHex:
          encryptionPublicKeyHex ?? this.encryptionPublicKeyHex,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (signingPublicKeyHex.present) {
      map['signing_public_key_hex'] = Variable<String>(
        signingPublicKeyHex.value,
      );
    }
    if (encryptionPublicKeyHex.present) {
      map['encryption_public_key_hex'] = Variable<String>(
        encryptionPublicKeyHex.value,
      );
    }
    if (createdAtEpochMs.present) {
      map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IdentityTableCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('signingPublicKeyHex: $signingPublicKeyHex, ')
          ..write('encryptionPublicKeyHex: $encryptionPublicKeyHex, ')
          ..write('createdAtEpochMs: $createdAtEpochMs')
          ..write(')'))
        .toString();
  }
}

class $ContactsTableTable extends ContactsTable
    with TableInfo<$ContactsTableTable, ContactRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContactsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _signingPublicKeyHexMeta =
      const VerificationMeta('signingPublicKeyHex');
  @override
  late final GeneratedColumn<String> signingPublicKeyHex =
      GeneratedColumn<String>(
        'signing_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
      );
  static const VerificationMeta _encryptionPublicKeyHexMeta =
      const VerificationMeta('encryptionPublicKeyHex');
  @override
  late final GeneratedColumn<String> encryptionPublicKeyHex =
      GeneratedColumn<String>(
        'encryption_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
      );
  static const VerificationMeta _isVerifiedMeta = const VerificationMeta(
    'isVerified',
  );
  @override
  late final GeneratedColumn<bool> isVerified = GeneratedColumn<bool>(
    'is_verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_verified" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _receiptsEnabledMeta = const VerificationMeta(
    'receiptsEnabled',
  );
  @override
  late final GeneratedColumn<bool> receiptsEnabled = GeneratedColumn<bool>(
    'receipts_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("receipts_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtEpochMsMeta = const VerificationMeta(
    'createdAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> createdAtEpochMs = GeneratedColumn<int>(
    'created_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    signingPublicKeyHex,
    encryptionPublicKeyHex,
    isVerified,
    receiptsEnabled,
    createdAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'contacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContactRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('signing_public_key_hex')) {
      context.handle(
        _signingPublicKeyHexMeta,
        signingPublicKeyHex.isAcceptableOrUnknown(
          data['signing_public_key_hex']!,
          _signingPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_signingPublicKeyHexMeta);
    }
    if (data.containsKey('encryption_public_key_hex')) {
      context.handle(
        _encryptionPublicKeyHexMeta,
        encryptionPublicKeyHex.isAcceptableOrUnknown(
          data['encryption_public_key_hex']!,
          _encryptionPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptionPublicKeyHexMeta);
    }
    if (data.containsKey('is_verified')) {
      context.handle(
        _isVerifiedMeta,
        isVerified.isAcceptableOrUnknown(data['is_verified']!, _isVerifiedMeta),
      );
    }
    if (data.containsKey('receipts_enabled')) {
      context.handle(
        _receiptsEnabledMeta,
        receiptsEnabled.isAcceptableOrUnknown(
          data['receipts_enabled']!,
          _receiptsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('created_at_epoch_ms')) {
      context.handle(
        _createdAtEpochMsMeta,
        createdAtEpochMs.isAcceptableOrUnknown(
          data['created_at_epoch_ms']!,
          _createdAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtEpochMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContactRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContactRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      signingPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signing_public_key_hex'],
      )!,
      encryptionPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encryption_public_key_hex'],
      )!,
      isVerified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_verified'],
      )!,
      receiptsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}receipts_enabled'],
      )!,
      createdAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_epoch_ms'],
      )!,
    );
  }

  @override
  $ContactsTableTable createAlias(String alias) {
    return $ContactsTableTable(attachedDatabase, alias);
  }
}

class ContactRow extends DataClass implements Insertable<ContactRow> {
  final String id;
  final String displayName;
  final String signingPublicKeyHex;
  final String encryptionPublicKeyHex;
  final bool isVerified;
  final bool receiptsEnabled;
  final int createdAtEpochMs;
  const ContactRow({
    required this.id,
    required this.displayName,
    required this.signingPublicKeyHex,
    required this.encryptionPublicKeyHex,
    required this.isVerified,
    required this.receiptsEnabled,
    required this.createdAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['signing_public_key_hex'] = Variable<String>(signingPublicKeyHex);
    map['encryption_public_key_hex'] = Variable<String>(encryptionPublicKeyHex);
    map['is_verified'] = Variable<bool>(isVerified);
    map['receipts_enabled'] = Variable<bool>(receiptsEnabled);
    map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs);
    return map;
  }

  ContactsTableCompanion toCompanion(bool nullToAbsent) {
    return ContactsTableCompanion(
      id: Value(id),
      displayName: Value(displayName),
      signingPublicKeyHex: Value(signingPublicKeyHex),
      encryptionPublicKeyHex: Value(encryptionPublicKeyHex),
      isVerified: Value(isVerified),
      receiptsEnabled: Value(receiptsEnabled),
      createdAtEpochMs: Value(createdAtEpochMs),
    );
  }

  factory ContactRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContactRow(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      signingPublicKeyHex: serializer.fromJson<String>(
        json['signingPublicKeyHex'],
      ),
      encryptionPublicKeyHex: serializer.fromJson<String>(
        json['encryptionPublicKeyHex'],
      ),
      isVerified: serializer.fromJson<bool>(json['isVerified']),
      receiptsEnabled: serializer.fromJson<bool>(json['receiptsEnabled']),
      createdAtEpochMs: serializer.fromJson<int>(json['createdAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'signingPublicKeyHex': serializer.toJson<String>(signingPublicKeyHex),
      'encryptionPublicKeyHex': serializer.toJson<String>(
        encryptionPublicKeyHex,
      ),
      'isVerified': serializer.toJson<bool>(isVerified),
      'receiptsEnabled': serializer.toJson<bool>(receiptsEnabled),
      'createdAtEpochMs': serializer.toJson<int>(createdAtEpochMs),
    };
  }

  ContactRow copyWith({
    String? id,
    String? displayName,
    String? signingPublicKeyHex,
    String? encryptionPublicKeyHex,
    bool? isVerified,
    bool? receiptsEnabled,
    int? createdAtEpochMs,
  }) => ContactRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    signingPublicKeyHex: signingPublicKeyHex ?? this.signingPublicKeyHex,
    encryptionPublicKeyHex:
        encryptionPublicKeyHex ?? this.encryptionPublicKeyHex,
    isVerified: isVerified ?? this.isVerified,
    receiptsEnabled: receiptsEnabled ?? this.receiptsEnabled,
    createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
  );
  ContactRow copyWithCompanion(ContactsTableCompanion data) {
    return ContactRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      signingPublicKeyHex: data.signingPublicKeyHex.present
          ? data.signingPublicKeyHex.value
          : this.signingPublicKeyHex,
      encryptionPublicKeyHex: data.encryptionPublicKeyHex.present
          ? data.encryptionPublicKeyHex.value
          : this.encryptionPublicKeyHex,
      isVerified: data.isVerified.present
          ? data.isVerified.value
          : this.isVerified,
      receiptsEnabled: data.receiptsEnabled.present
          ? data.receiptsEnabled.value
          : this.receiptsEnabled,
      createdAtEpochMs: data.createdAtEpochMs.present
          ? data.createdAtEpochMs.value
          : this.createdAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContactRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('signingPublicKeyHex: $signingPublicKeyHex, ')
          ..write('encryptionPublicKeyHex: $encryptionPublicKeyHex, ')
          ..write('isVerified: $isVerified, ')
          ..write('receiptsEnabled: $receiptsEnabled, ')
          ..write('createdAtEpochMs: $createdAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    signingPublicKeyHex,
    encryptionPublicKeyHex,
    isVerified,
    receiptsEnabled,
    createdAtEpochMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContactRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.signingPublicKeyHex == this.signingPublicKeyHex &&
          other.encryptionPublicKeyHex == this.encryptionPublicKeyHex &&
          other.isVerified == this.isVerified &&
          other.receiptsEnabled == this.receiptsEnabled &&
          other.createdAtEpochMs == this.createdAtEpochMs);
}

class ContactsTableCompanion extends UpdateCompanion<ContactRow> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> signingPublicKeyHex;
  final Value<String> encryptionPublicKeyHex;
  final Value<bool> isVerified;
  final Value<bool> receiptsEnabled;
  final Value<int> createdAtEpochMs;
  final Value<int> rowid;
  const ContactsTableCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.signingPublicKeyHex = const Value.absent(),
    this.encryptionPublicKeyHex = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.receiptsEnabled = const Value.absent(),
    this.createdAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContactsTableCompanion.insert({
    required String id,
    required String displayName,
    required String signingPublicKeyHex,
    required String encryptionPublicKeyHex,
    this.isVerified = const Value.absent(),
    this.receiptsEnabled = const Value.absent(),
    required int createdAtEpochMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       signingPublicKeyHex = Value(signingPublicKeyHex),
       encryptionPublicKeyHex = Value(encryptionPublicKeyHex),
       createdAtEpochMs = Value(createdAtEpochMs);
  static Insertable<ContactRow> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? signingPublicKeyHex,
    Expression<String>? encryptionPublicKeyHex,
    Expression<bool>? isVerified,
    Expression<bool>? receiptsEnabled,
    Expression<int>? createdAtEpochMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (signingPublicKeyHex != null)
        'signing_public_key_hex': signingPublicKeyHex,
      if (encryptionPublicKeyHex != null)
        'encryption_public_key_hex': encryptionPublicKeyHex,
      if (isVerified != null) 'is_verified': isVerified,
      if (receiptsEnabled != null) 'receipts_enabled': receiptsEnabled,
      if (createdAtEpochMs != null) 'created_at_epoch_ms': createdAtEpochMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContactsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? signingPublicKeyHex,
    Value<String>? encryptionPublicKeyHex,
    Value<bool>? isVerified,
    Value<bool>? receiptsEnabled,
    Value<int>? createdAtEpochMs,
    Value<int>? rowid,
  }) {
    return ContactsTableCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      signingPublicKeyHex: signingPublicKeyHex ?? this.signingPublicKeyHex,
      encryptionPublicKeyHex:
          encryptionPublicKeyHex ?? this.encryptionPublicKeyHex,
      isVerified: isVerified ?? this.isVerified,
      receiptsEnabled: receiptsEnabled ?? this.receiptsEnabled,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (signingPublicKeyHex.present) {
      map['signing_public_key_hex'] = Variable<String>(
        signingPublicKeyHex.value,
      );
    }
    if (encryptionPublicKeyHex.present) {
      map['encryption_public_key_hex'] = Variable<String>(
        encryptionPublicKeyHex.value,
      );
    }
    if (isVerified.present) {
      map['is_verified'] = Variable<bool>(isVerified.value);
    }
    if (receiptsEnabled.present) {
      map['receipts_enabled'] = Variable<bool>(receiptsEnabled.value);
    }
    if (createdAtEpochMs.present) {
      map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContactsTableCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('signingPublicKeyHex: $signingPublicKeyHex, ')
          ..write('encryptionPublicKeyHex: $encryptionPublicKeyHex, ')
          ..write('isVerified: $isVerified, ')
          ..write('receiptsEnabled: $receiptsEnabled, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversationsTableTable extends ConversationsTable
    with TableInfo<$ConversationsTableTable, ConversationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contactIdMeta = const VerificationMeta(
    'contactId',
  );
  @override
  late final GeneratedColumn<String> contactId = GeneratedColumn<String>(
    'contact_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES contacts (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _lastMessagePreviewMeta =
      const VerificationMeta('lastMessagePreview');
  @override
  late final GeneratedColumn<String> lastMessagePreview =
      GeneratedColumn<String>(
        'last_message_preview',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastMessageAtEpochMsMeta =
      const VerificationMeta('lastMessageAtEpochMs');
  @override
  late final GeneratedColumn<int> lastMessageAtEpochMs = GeneratedColumn<int>(
    'last_message_at_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unreadCountMeta = const VerificationMeta(
    'unreadCount',
  );
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
    'unread_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contactId,
    lastMessagePreview,
    lastMessageAtEpochMs,
    unreadCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('contact_id')) {
      context.handle(
        _contactIdMeta,
        contactId.isAcceptableOrUnknown(data['contact_id']!, _contactIdMeta),
      );
    } else if (isInserting) {
      context.missing(_contactIdMeta);
    }
    if (data.containsKey('last_message_preview')) {
      context.handle(
        _lastMessagePreviewMeta,
        lastMessagePreview.isAcceptableOrUnknown(
          data['last_message_preview']!,
          _lastMessagePreviewMeta,
        ),
      );
    }
    if (data.containsKey('last_message_at_epoch_ms')) {
      context.handle(
        _lastMessageAtEpochMsMeta,
        lastMessageAtEpochMs.isAcceptableOrUnknown(
          data['last_message_at_epoch_ms']!,
          _lastMessageAtEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('unread_count')) {
      context.handle(
        _unreadCountMeta,
        unreadCount.isAcceptableOrUnknown(
          data['unread_count']!,
          _unreadCountMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      contactId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_id'],
      )!,
      lastMessagePreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_preview'],
      ),
      lastMessageAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_message_at_epoch_ms'],
      ),
      unreadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread_count'],
      )!,
    );
  }

  @override
  $ConversationsTableTable createAlias(String alias) {
    return $ConversationsTableTable(attachedDatabase, alias);
  }
}

class ConversationRow extends DataClass implements Insertable<ConversationRow> {
  final String id;
  final String contactId;
  final String? lastMessagePreview;
  final int? lastMessageAtEpochMs;
  final int unreadCount;
  const ConversationRow({
    required this.id,
    required this.contactId,
    this.lastMessagePreview,
    this.lastMessageAtEpochMs,
    required this.unreadCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['contact_id'] = Variable<String>(contactId);
    if (!nullToAbsent || lastMessagePreview != null) {
      map['last_message_preview'] = Variable<String>(lastMessagePreview);
    }
    if (!nullToAbsent || lastMessageAtEpochMs != null) {
      map['last_message_at_epoch_ms'] = Variable<int>(lastMessageAtEpochMs);
    }
    map['unread_count'] = Variable<int>(unreadCount);
    return map;
  }

  ConversationsTableCompanion toCompanion(bool nullToAbsent) {
    return ConversationsTableCompanion(
      id: Value(id),
      contactId: Value(contactId),
      lastMessagePreview: lastMessagePreview == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessagePreview),
      lastMessageAtEpochMs: lastMessageAtEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageAtEpochMs),
      unreadCount: Value(unreadCount),
    );
  }

  factory ConversationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationRow(
      id: serializer.fromJson<String>(json['id']),
      contactId: serializer.fromJson<String>(json['contactId']),
      lastMessagePreview: serializer.fromJson<String?>(
        json['lastMessagePreview'],
      ),
      lastMessageAtEpochMs: serializer.fromJson<int?>(
        json['lastMessageAtEpochMs'],
      ),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'contactId': serializer.toJson<String>(contactId),
      'lastMessagePreview': serializer.toJson<String?>(lastMessagePreview),
      'lastMessageAtEpochMs': serializer.toJson<int?>(lastMessageAtEpochMs),
      'unreadCount': serializer.toJson<int>(unreadCount),
    };
  }

  ConversationRow copyWith({
    String? id,
    String? contactId,
    Value<String?> lastMessagePreview = const Value.absent(),
    Value<int?> lastMessageAtEpochMs = const Value.absent(),
    int? unreadCount,
  }) => ConversationRow(
    id: id ?? this.id,
    contactId: contactId ?? this.contactId,
    lastMessagePreview: lastMessagePreview.present
        ? lastMessagePreview.value
        : this.lastMessagePreview,
    lastMessageAtEpochMs: lastMessageAtEpochMs.present
        ? lastMessageAtEpochMs.value
        : this.lastMessageAtEpochMs,
    unreadCount: unreadCount ?? this.unreadCount,
  );
  ConversationRow copyWithCompanion(ConversationsTableCompanion data) {
    return ConversationRow(
      id: data.id.present ? data.id.value : this.id,
      contactId: data.contactId.present ? data.contactId.value : this.contactId,
      lastMessagePreview: data.lastMessagePreview.present
          ? data.lastMessagePreview.value
          : this.lastMessagePreview,
      lastMessageAtEpochMs: data.lastMessageAtEpochMs.present
          ? data.lastMessageAtEpochMs.value
          : this.lastMessageAtEpochMs,
      unreadCount: data.unreadCount.present
          ? data.unreadCount.value
          : this.unreadCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationRow(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('lastMessagePreview: $lastMessagePreview, ')
          ..write('lastMessageAtEpochMs: $lastMessageAtEpochMs, ')
          ..write('unreadCount: $unreadCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contactId,
    lastMessagePreview,
    lastMessageAtEpochMs,
    unreadCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationRow &&
          other.id == this.id &&
          other.contactId == this.contactId &&
          other.lastMessagePreview == this.lastMessagePreview &&
          other.lastMessageAtEpochMs == this.lastMessageAtEpochMs &&
          other.unreadCount == this.unreadCount);
}

class ConversationsTableCompanion extends UpdateCompanion<ConversationRow> {
  final Value<String> id;
  final Value<String> contactId;
  final Value<String?> lastMessagePreview;
  final Value<int?> lastMessageAtEpochMs;
  final Value<int> unreadCount;
  final Value<int> rowid;
  const ConversationsTableCompanion({
    this.id = const Value.absent(),
    this.contactId = const Value.absent(),
    this.lastMessagePreview = const Value.absent(),
    this.lastMessageAtEpochMs = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationsTableCompanion.insert({
    required String id,
    required String contactId,
    this.lastMessagePreview = const Value.absent(),
    this.lastMessageAtEpochMs = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       contactId = Value(contactId);
  static Insertable<ConversationRow> custom({
    Expression<String>? id,
    Expression<String>? contactId,
    Expression<String>? lastMessagePreview,
    Expression<int>? lastMessageAtEpochMs,
    Expression<int>? unreadCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contactId != null) 'contact_id': contactId,
      if (lastMessagePreview != null)
        'last_message_preview': lastMessagePreview,
      if (lastMessageAtEpochMs != null)
        'last_message_at_epoch_ms': lastMessageAtEpochMs,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? contactId,
    Value<String?>? lastMessagePreview,
    Value<int?>? lastMessageAtEpochMs,
    Value<int>? unreadCount,
    Value<int>? rowid,
  }) {
    return ConversationsTableCompanion(
      id: id ?? this.id,
      contactId: contactId ?? this.contactId,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAtEpochMs: lastMessageAtEpochMs ?? this.lastMessageAtEpochMs,
      unreadCount: unreadCount ?? this.unreadCount,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (contactId.present) {
      map['contact_id'] = Variable<String>(contactId.value);
    }
    if (lastMessagePreview.present) {
      map['last_message_preview'] = Variable<String>(lastMessagePreview.value);
    }
    if (lastMessageAtEpochMs.present) {
      map['last_message_at_epoch_ms'] = Variable<int>(
        lastMessageAtEpochMs.value,
      );
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsTableCompanion(')
          ..write('id: $id, ')
          ..write('contactId: $contactId, ')
          ..write('lastMessagePreview: $lastMessagePreview, ')
          ..write('lastMessageAtEpochMs: $lastMessageAtEpochMs, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessagesTableTable extends MessagesTable
    with TableInfo<$MessagesTableTable, MessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conversations (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _msgIdHexMeta = const VerificationMeta(
    'msgIdHex',
  );
  @override
  late final GeneratedColumn<String> msgIdHex = GeneratedColumn<String>(
    'msg_id_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _senderPublicKeyHexMeta =
      const VerificationMeta('senderPublicKeyHex');
  @override
  late final GeneratedColumn<String> senderPublicKeyHex =
      GeneratedColumn<String>(
        'sender_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _isOutgoingMeta = const VerificationMeta(
    'isOutgoing',
  );
  @override
  late final GeneratedColumn<bool> isOutgoing = GeneratedColumn<bool>(
    'is_outgoing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_outgoing" IN (0, 1))',
    ),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replyToMsgIdHexMeta = const VerificationMeta(
    'replyToMsgIdHex',
  );
  @override
  late final GeneratedColumn<String> replyToMsgIdHex = GeneratedColumn<String>(
    'reply_to_msg_id_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtEpochMsMeta = const VerificationMeta(
    'createdAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> createdAtEpochMs = GeneratedColumn<int>(
    'created_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtEpochMsMeta = const VerificationMeta(
    'expiresAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtEpochMs = GeneratedColumn<int>(
    'expires_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deliveredAtEpochMsMeta =
      const VerificationMeta('deliveredAtEpochMs');
  @override
  late final GeneratedColumn<int> deliveredAtEpochMs = GeneratedColumn<int>(
    'delivered_at_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    conversationId,
    msgIdHex,
    senderPublicKeyHex,
    isOutgoing,
    body,
    replyToMsgIdHex,
    status,
    createdAtEpochMs,
    expiresAtEpochMs,
    deliveredAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('msg_id_hex')) {
      context.handle(
        _msgIdHexMeta,
        msgIdHex.isAcceptableOrUnknown(data['msg_id_hex']!, _msgIdHexMeta),
      );
    } else if (isInserting) {
      context.missing(_msgIdHexMeta);
    }
    if (data.containsKey('sender_public_key_hex')) {
      context.handle(
        _senderPublicKeyHexMeta,
        senderPublicKeyHex.isAcceptableOrUnknown(
          data['sender_public_key_hex']!,
          _senderPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_senderPublicKeyHexMeta);
    }
    if (data.containsKey('is_outgoing')) {
      context.handle(
        _isOutgoingMeta,
        isOutgoing.isAcceptableOrUnknown(data['is_outgoing']!, _isOutgoingMeta),
      );
    } else if (isInserting) {
      context.missing(_isOutgoingMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('reply_to_msg_id_hex')) {
      context.handle(
        _replyToMsgIdHexMeta,
        replyToMsgIdHex.isAcceptableOrUnknown(
          data['reply_to_msg_id_hex']!,
          _replyToMsgIdHexMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at_epoch_ms')) {
      context.handle(
        _createdAtEpochMsMeta,
        createdAtEpochMs.isAcceptableOrUnknown(
          data['created_at_epoch_ms']!,
          _createdAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtEpochMsMeta);
    }
    if (data.containsKey('expires_at_epoch_ms')) {
      context.handle(
        _expiresAtEpochMsMeta,
        expiresAtEpochMs.isAcceptableOrUnknown(
          data['expires_at_epoch_ms']!,
          _expiresAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtEpochMsMeta);
    }
    if (data.containsKey('delivered_at_epoch_ms')) {
      context.handle(
        _deliveredAtEpochMsMeta,
        deliveredAtEpochMs.isAcceptableOrUnknown(
          data['delivered_at_epoch_ms']!,
          _deliveredAtEpochMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      msgIdHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}msg_id_hex'],
      )!,
      senderPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_public_key_hex'],
      )!,
      isOutgoing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_outgoing'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      replyToMsgIdHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply_to_msg_id_hex'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_epoch_ms'],
      )!,
      expiresAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_epoch_ms'],
      )!,
      deliveredAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delivered_at_epoch_ms'],
      ),
    );
  }

  @override
  $MessagesTableTable createAlias(String alias) {
    return $MessagesTableTable(attachedDatabase, alias);
  }
}

class MessageRow extends DataClass implements Insertable<MessageRow> {
  final String id;
  final String conversationId;
  final String msgIdHex;
  final String senderPublicKeyHex;
  final bool isOutgoing;
  final String body;
  final String? replyToMsgIdHex;
  final String status;
  final int createdAtEpochMs;
  final int expiresAtEpochMs;
  final int? deliveredAtEpochMs;
  const MessageRow({
    required this.id,
    required this.conversationId,
    required this.msgIdHex,
    required this.senderPublicKeyHex,
    required this.isOutgoing,
    required this.body,
    this.replyToMsgIdHex,
    required this.status,
    required this.createdAtEpochMs,
    required this.expiresAtEpochMs,
    this.deliveredAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    map['msg_id_hex'] = Variable<String>(msgIdHex);
    map['sender_public_key_hex'] = Variable<String>(senderPublicKeyHex);
    map['is_outgoing'] = Variable<bool>(isOutgoing);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || replyToMsgIdHex != null) {
      map['reply_to_msg_id_hex'] = Variable<String>(replyToMsgIdHex);
    }
    map['status'] = Variable<String>(status);
    map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs);
    map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs);
    if (!nullToAbsent || deliveredAtEpochMs != null) {
      map['delivered_at_epoch_ms'] = Variable<int>(deliveredAtEpochMs);
    }
    return map;
  }

  MessagesTableCompanion toCompanion(bool nullToAbsent) {
    return MessagesTableCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      msgIdHex: Value(msgIdHex),
      senderPublicKeyHex: Value(senderPublicKeyHex),
      isOutgoing: Value(isOutgoing),
      body: Value(body),
      replyToMsgIdHex: replyToMsgIdHex == null && nullToAbsent
          ? const Value.absent()
          : Value(replyToMsgIdHex),
      status: Value(status),
      createdAtEpochMs: Value(createdAtEpochMs),
      expiresAtEpochMs: Value(expiresAtEpochMs),
      deliveredAtEpochMs: deliveredAtEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveredAtEpochMs),
    );
  }

  factory MessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageRow(
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      msgIdHex: serializer.fromJson<String>(json['msgIdHex']),
      senderPublicKeyHex: serializer.fromJson<String>(
        json['senderPublicKeyHex'],
      ),
      isOutgoing: serializer.fromJson<bool>(json['isOutgoing']),
      body: serializer.fromJson<String>(json['body']),
      replyToMsgIdHex: serializer.fromJson<String?>(json['replyToMsgIdHex']),
      status: serializer.fromJson<String>(json['status']),
      createdAtEpochMs: serializer.fromJson<int>(json['createdAtEpochMs']),
      expiresAtEpochMs: serializer.fromJson<int>(json['expiresAtEpochMs']),
      deliveredAtEpochMs: serializer.fromJson<int?>(json['deliveredAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'msgIdHex': serializer.toJson<String>(msgIdHex),
      'senderPublicKeyHex': serializer.toJson<String>(senderPublicKeyHex),
      'isOutgoing': serializer.toJson<bool>(isOutgoing),
      'body': serializer.toJson<String>(body),
      'replyToMsgIdHex': serializer.toJson<String?>(replyToMsgIdHex),
      'status': serializer.toJson<String>(status),
      'createdAtEpochMs': serializer.toJson<int>(createdAtEpochMs),
      'expiresAtEpochMs': serializer.toJson<int>(expiresAtEpochMs),
      'deliveredAtEpochMs': serializer.toJson<int?>(deliveredAtEpochMs),
    };
  }

  MessageRow copyWith({
    String? id,
    String? conversationId,
    String? msgIdHex,
    String? senderPublicKeyHex,
    bool? isOutgoing,
    String? body,
    Value<String?> replyToMsgIdHex = const Value.absent(),
    String? status,
    int? createdAtEpochMs,
    int? expiresAtEpochMs,
    Value<int?> deliveredAtEpochMs = const Value.absent(),
  }) => MessageRow(
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    msgIdHex: msgIdHex ?? this.msgIdHex,
    senderPublicKeyHex: senderPublicKeyHex ?? this.senderPublicKeyHex,
    isOutgoing: isOutgoing ?? this.isOutgoing,
    body: body ?? this.body,
    replyToMsgIdHex: replyToMsgIdHex.present
        ? replyToMsgIdHex.value
        : this.replyToMsgIdHex,
    status: status ?? this.status,
    createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
    expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
    deliveredAtEpochMs: deliveredAtEpochMs.present
        ? deliveredAtEpochMs.value
        : this.deliveredAtEpochMs,
  );
  MessageRow copyWithCompanion(MessagesTableCompanion data) {
    return MessageRow(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      msgIdHex: data.msgIdHex.present ? data.msgIdHex.value : this.msgIdHex,
      senderPublicKeyHex: data.senderPublicKeyHex.present
          ? data.senderPublicKeyHex.value
          : this.senderPublicKeyHex,
      isOutgoing: data.isOutgoing.present
          ? data.isOutgoing.value
          : this.isOutgoing,
      body: data.body.present ? data.body.value : this.body,
      replyToMsgIdHex: data.replyToMsgIdHex.present
          ? data.replyToMsgIdHex.value
          : this.replyToMsgIdHex,
      status: data.status.present ? data.status.value : this.status,
      createdAtEpochMs: data.createdAtEpochMs.present
          ? data.createdAtEpochMs.value
          : this.createdAtEpochMs,
      expiresAtEpochMs: data.expiresAtEpochMs.present
          ? data.expiresAtEpochMs.value
          : this.expiresAtEpochMs,
      deliveredAtEpochMs: data.deliveredAtEpochMs.present
          ? data.deliveredAtEpochMs.value
          : this.deliveredAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageRow(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('senderPublicKeyHex: $senderPublicKeyHex, ')
          ..write('isOutgoing: $isOutgoing, ')
          ..write('body: $body, ')
          ..write('replyToMsgIdHex: $replyToMsgIdHex, ')
          ..write('status: $status, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('deliveredAtEpochMs: $deliveredAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    msgIdHex,
    senderPublicKeyHex,
    isOutgoing,
    body,
    replyToMsgIdHex,
    status,
    createdAtEpochMs,
    expiresAtEpochMs,
    deliveredAtEpochMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageRow &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.msgIdHex == this.msgIdHex &&
          other.senderPublicKeyHex == this.senderPublicKeyHex &&
          other.isOutgoing == this.isOutgoing &&
          other.body == this.body &&
          other.replyToMsgIdHex == this.replyToMsgIdHex &&
          other.status == this.status &&
          other.createdAtEpochMs == this.createdAtEpochMs &&
          other.expiresAtEpochMs == this.expiresAtEpochMs &&
          other.deliveredAtEpochMs == this.deliveredAtEpochMs);
}

class MessagesTableCompanion extends UpdateCompanion<MessageRow> {
  final Value<String> id;
  final Value<String> conversationId;
  final Value<String> msgIdHex;
  final Value<String> senderPublicKeyHex;
  final Value<bool> isOutgoing;
  final Value<String> body;
  final Value<String?> replyToMsgIdHex;
  final Value<String> status;
  final Value<int> createdAtEpochMs;
  final Value<int> expiresAtEpochMs;
  final Value<int?> deliveredAtEpochMs;
  final Value<int> rowid;
  const MessagesTableCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.msgIdHex = const Value.absent(),
    this.senderPublicKeyHex = const Value.absent(),
    this.isOutgoing = const Value.absent(),
    this.body = const Value.absent(),
    this.replyToMsgIdHex = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAtEpochMs = const Value.absent(),
    this.expiresAtEpochMs = const Value.absent(),
    this.deliveredAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesTableCompanion.insert({
    required String id,
    required String conversationId,
    required String msgIdHex,
    required String senderPublicKeyHex,
    required bool isOutgoing,
    required String body,
    this.replyToMsgIdHex = const Value.absent(),
    required String status,
    required int createdAtEpochMs,
    required int expiresAtEpochMs,
    this.deliveredAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       conversationId = Value(conversationId),
       msgIdHex = Value(msgIdHex),
       senderPublicKeyHex = Value(senderPublicKeyHex),
       isOutgoing = Value(isOutgoing),
       body = Value(body),
       status = Value(status),
       createdAtEpochMs = Value(createdAtEpochMs),
       expiresAtEpochMs = Value(expiresAtEpochMs);
  static Insertable<MessageRow> custom({
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<String>? msgIdHex,
    Expression<String>? senderPublicKeyHex,
    Expression<bool>? isOutgoing,
    Expression<String>? body,
    Expression<String>? replyToMsgIdHex,
    Expression<String>? status,
    Expression<int>? createdAtEpochMs,
    Expression<int>? expiresAtEpochMs,
    Expression<int>? deliveredAtEpochMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (msgIdHex != null) 'msg_id_hex': msgIdHex,
      if (senderPublicKeyHex != null)
        'sender_public_key_hex': senderPublicKeyHex,
      if (isOutgoing != null) 'is_outgoing': isOutgoing,
      if (body != null) 'body': body,
      if (replyToMsgIdHex != null) 'reply_to_msg_id_hex': replyToMsgIdHex,
      if (status != null) 'status': status,
      if (createdAtEpochMs != null) 'created_at_epoch_ms': createdAtEpochMs,
      if (expiresAtEpochMs != null) 'expires_at_epoch_ms': expiresAtEpochMs,
      if (deliveredAtEpochMs != null)
        'delivered_at_epoch_ms': deliveredAtEpochMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? conversationId,
    Value<String>? msgIdHex,
    Value<String>? senderPublicKeyHex,
    Value<bool>? isOutgoing,
    Value<String>? body,
    Value<String?>? replyToMsgIdHex,
    Value<String>? status,
    Value<int>? createdAtEpochMs,
    Value<int>? expiresAtEpochMs,
    Value<int?>? deliveredAtEpochMs,
    Value<int>? rowid,
  }) {
    return MessagesTableCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      msgIdHex: msgIdHex ?? this.msgIdHex,
      senderPublicKeyHex: senderPublicKeyHex ?? this.senderPublicKeyHex,
      isOutgoing: isOutgoing ?? this.isOutgoing,
      body: body ?? this.body,
      replyToMsgIdHex: replyToMsgIdHex ?? this.replyToMsgIdHex,
      status: status ?? this.status,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
      expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
      deliveredAtEpochMs: deliveredAtEpochMs ?? this.deliveredAtEpochMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (msgIdHex.present) {
      map['msg_id_hex'] = Variable<String>(msgIdHex.value);
    }
    if (senderPublicKeyHex.present) {
      map['sender_public_key_hex'] = Variable<String>(senderPublicKeyHex.value);
    }
    if (isOutgoing.present) {
      map['is_outgoing'] = Variable<bool>(isOutgoing.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (replyToMsgIdHex.present) {
      map['reply_to_msg_id_hex'] = Variable<String>(replyToMsgIdHex.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAtEpochMs.present) {
      map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs.value);
    }
    if (expiresAtEpochMs.present) {
      map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs.value);
    }
    if (deliveredAtEpochMs.present) {
      map['delivered_at_epoch_ms'] = Variable<int>(deliveredAtEpochMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesTableCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('senderPublicKeyHex: $senderPublicKeyHex, ')
          ..write('isOutgoing: $isOutgoing, ')
          ..write('body: $body, ')
          ..write('replyToMsgIdHex: $replyToMsgIdHex, ')
          ..write('status: $status, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('deliveredAtEpochMs: $deliveredAtEpochMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RelayEnvelopesTableTable extends RelayEnvelopesTable
    with TableInfo<$RelayEnvelopesTableTable, RelayEnvelopeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RelayEnvelopesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _msgIdHexMeta = const VerificationMeta(
    'msgIdHex',
  );
  @override
  late final GeneratedColumn<String> msgIdHex = GeneratedColumn<String>(
    'msg_id_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawBytesMeta = const VerificationMeta(
    'rawBytes',
  );
  @override
  late final GeneratedColumn<Uint8List> rawBytes = GeneratedColumn<Uint8List>(
    'raw_bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtEpochMsMeta = const VerificationMeta(
    'expiresAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtEpochMs = GeneratedColumn<int>(
    'expires_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hopsLeftMeta = const VerificationMeta(
    'hopsLeft',
  );
  @override
  late final GeneratedColumn<int> hopsLeft = GeneratedColumn<int>(
    'hops_left',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _copiesLeftMeta = const VerificationMeta(
    'copiesLeft',
  );
  @override
  late final GeneratedColumn<int> copiesLeft = GeneratedColumn<int>(
    'copies_left',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstSeenAtEpochMsMeta =
      const VerificationMeta('firstSeenAtEpochMs');
  @override
  late final GeneratedColumn<int> firstSeenAtEpochMs = GeneratedColumn<int>(
    'first_seen_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isOwnMessageMeta = const VerificationMeta(
    'isOwnMessage',
  );
  @override
  late final GeneratedColumn<bool> isOwnMessage = GeneratedColumn<bool>(
    'is_own_message',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_own_message" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    msgIdHex,
    rawBytes,
    sizeBytes,
    expiresAtEpochMs,
    hopsLeft,
    copiesLeft,
    priority,
    firstSeenAtEpochMs,
    isOwnMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'relay_envelopes';
  @override
  VerificationContext validateIntegrity(
    Insertable<RelayEnvelopeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('msg_id_hex')) {
      context.handle(
        _msgIdHexMeta,
        msgIdHex.isAcceptableOrUnknown(data['msg_id_hex']!, _msgIdHexMeta),
      );
    } else if (isInserting) {
      context.missing(_msgIdHexMeta);
    }
    if (data.containsKey('raw_bytes')) {
      context.handle(
        _rawBytesMeta,
        rawBytes.isAcceptableOrUnknown(data['raw_bytes']!, _rawBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_rawBytesMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('expires_at_epoch_ms')) {
      context.handle(
        _expiresAtEpochMsMeta,
        expiresAtEpochMs.isAcceptableOrUnknown(
          data['expires_at_epoch_ms']!,
          _expiresAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtEpochMsMeta);
    }
    if (data.containsKey('hops_left')) {
      context.handle(
        _hopsLeftMeta,
        hopsLeft.isAcceptableOrUnknown(data['hops_left']!, _hopsLeftMeta),
      );
    } else if (isInserting) {
      context.missing(_hopsLeftMeta);
    }
    if (data.containsKey('copies_left')) {
      context.handle(
        _copiesLeftMeta,
        copiesLeft.isAcceptableOrUnknown(data['copies_left']!, _copiesLeftMeta),
      );
    } else if (isInserting) {
      context.missing(_copiesLeftMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    } else if (isInserting) {
      context.missing(_priorityMeta);
    }
    if (data.containsKey('first_seen_at_epoch_ms')) {
      context.handle(
        _firstSeenAtEpochMsMeta,
        firstSeenAtEpochMs.isAcceptableOrUnknown(
          data['first_seen_at_epoch_ms']!,
          _firstSeenAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstSeenAtEpochMsMeta);
    }
    if (data.containsKey('is_own_message')) {
      context.handle(
        _isOwnMessageMeta,
        isOwnMessage.isAcceptableOrUnknown(
          data['is_own_message']!,
          _isOwnMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {msgIdHex};
  @override
  RelayEnvelopeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RelayEnvelopeRow(
      msgIdHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}msg_id_hex'],
      )!,
      rawBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}raw_bytes'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      expiresAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_epoch_ms'],
      )!,
      hopsLeft: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hops_left'],
      )!,
      copiesLeft: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}copies_left'],
      )!,
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      firstSeenAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_seen_at_epoch_ms'],
      )!,
      isOwnMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_own_message'],
      )!,
    );
  }

  @override
  $RelayEnvelopesTableTable createAlias(String alias) {
    return $RelayEnvelopesTableTable(attachedDatabase, alias);
  }
}

class RelayEnvelopeRow extends DataClass
    implements Insertable<RelayEnvelopeRow> {
  final String msgIdHex;
  final Uint8List rawBytes;
  final int sizeBytes;
  final int expiresAtEpochMs;
  final int hopsLeft;
  final int copiesLeft;
  final int priority;
  final int firstSeenAtEpochMs;
  final bool isOwnMessage;
  const RelayEnvelopeRow({
    required this.msgIdHex,
    required this.rawBytes,
    required this.sizeBytes,
    required this.expiresAtEpochMs,
    required this.hopsLeft,
    required this.copiesLeft,
    required this.priority,
    required this.firstSeenAtEpochMs,
    required this.isOwnMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['msg_id_hex'] = Variable<String>(msgIdHex);
    map['raw_bytes'] = Variable<Uint8List>(rawBytes);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs);
    map['hops_left'] = Variable<int>(hopsLeft);
    map['copies_left'] = Variable<int>(copiesLeft);
    map['priority'] = Variable<int>(priority);
    map['first_seen_at_epoch_ms'] = Variable<int>(firstSeenAtEpochMs);
    map['is_own_message'] = Variable<bool>(isOwnMessage);
    return map;
  }

  RelayEnvelopesTableCompanion toCompanion(bool nullToAbsent) {
    return RelayEnvelopesTableCompanion(
      msgIdHex: Value(msgIdHex),
      rawBytes: Value(rawBytes),
      sizeBytes: Value(sizeBytes),
      expiresAtEpochMs: Value(expiresAtEpochMs),
      hopsLeft: Value(hopsLeft),
      copiesLeft: Value(copiesLeft),
      priority: Value(priority),
      firstSeenAtEpochMs: Value(firstSeenAtEpochMs),
      isOwnMessage: Value(isOwnMessage),
    );
  }

  factory RelayEnvelopeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RelayEnvelopeRow(
      msgIdHex: serializer.fromJson<String>(json['msgIdHex']),
      rawBytes: serializer.fromJson<Uint8List>(json['rawBytes']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      expiresAtEpochMs: serializer.fromJson<int>(json['expiresAtEpochMs']),
      hopsLeft: serializer.fromJson<int>(json['hopsLeft']),
      copiesLeft: serializer.fromJson<int>(json['copiesLeft']),
      priority: serializer.fromJson<int>(json['priority']),
      firstSeenAtEpochMs: serializer.fromJson<int>(json['firstSeenAtEpochMs']),
      isOwnMessage: serializer.fromJson<bool>(json['isOwnMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'msgIdHex': serializer.toJson<String>(msgIdHex),
      'rawBytes': serializer.toJson<Uint8List>(rawBytes),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'expiresAtEpochMs': serializer.toJson<int>(expiresAtEpochMs),
      'hopsLeft': serializer.toJson<int>(hopsLeft),
      'copiesLeft': serializer.toJson<int>(copiesLeft),
      'priority': serializer.toJson<int>(priority),
      'firstSeenAtEpochMs': serializer.toJson<int>(firstSeenAtEpochMs),
      'isOwnMessage': serializer.toJson<bool>(isOwnMessage),
    };
  }

  RelayEnvelopeRow copyWith({
    String? msgIdHex,
    Uint8List? rawBytes,
    int? sizeBytes,
    int? expiresAtEpochMs,
    int? hopsLeft,
    int? copiesLeft,
    int? priority,
    int? firstSeenAtEpochMs,
    bool? isOwnMessage,
  }) => RelayEnvelopeRow(
    msgIdHex: msgIdHex ?? this.msgIdHex,
    rawBytes: rawBytes ?? this.rawBytes,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
    hopsLeft: hopsLeft ?? this.hopsLeft,
    copiesLeft: copiesLeft ?? this.copiesLeft,
    priority: priority ?? this.priority,
    firstSeenAtEpochMs: firstSeenAtEpochMs ?? this.firstSeenAtEpochMs,
    isOwnMessage: isOwnMessage ?? this.isOwnMessage,
  );
  RelayEnvelopeRow copyWithCompanion(RelayEnvelopesTableCompanion data) {
    return RelayEnvelopeRow(
      msgIdHex: data.msgIdHex.present ? data.msgIdHex.value : this.msgIdHex,
      rawBytes: data.rawBytes.present ? data.rawBytes.value : this.rawBytes,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      expiresAtEpochMs: data.expiresAtEpochMs.present
          ? data.expiresAtEpochMs.value
          : this.expiresAtEpochMs,
      hopsLeft: data.hopsLeft.present ? data.hopsLeft.value : this.hopsLeft,
      copiesLeft: data.copiesLeft.present
          ? data.copiesLeft.value
          : this.copiesLeft,
      priority: data.priority.present ? data.priority.value : this.priority,
      firstSeenAtEpochMs: data.firstSeenAtEpochMs.present
          ? data.firstSeenAtEpochMs.value
          : this.firstSeenAtEpochMs,
      isOwnMessage: data.isOwnMessage.present
          ? data.isOwnMessage.value
          : this.isOwnMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RelayEnvelopeRow(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('rawBytes: $rawBytes, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('hopsLeft: $hopsLeft, ')
          ..write('copiesLeft: $copiesLeft, ')
          ..write('priority: $priority, ')
          ..write('firstSeenAtEpochMs: $firstSeenAtEpochMs, ')
          ..write('isOwnMessage: $isOwnMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    msgIdHex,
    $driftBlobEquality.hash(rawBytes),
    sizeBytes,
    expiresAtEpochMs,
    hopsLeft,
    copiesLeft,
    priority,
    firstSeenAtEpochMs,
    isOwnMessage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RelayEnvelopeRow &&
          other.msgIdHex == this.msgIdHex &&
          $driftBlobEquality.equals(other.rawBytes, this.rawBytes) &&
          other.sizeBytes == this.sizeBytes &&
          other.expiresAtEpochMs == this.expiresAtEpochMs &&
          other.hopsLeft == this.hopsLeft &&
          other.copiesLeft == this.copiesLeft &&
          other.priority == this.priority &&
          other.firstSeenAtEpochMs == this.firstSeenAtEpochMs &&
          other.isOwnMessage == this.isOwnMessage);
}

class RelayEnvelopesTableCompanion extends UpdateCompanion<RelayEnvelopeRow> {
  final Value<String> msgIdHex;
  final Value<Uint8List> rawBytes;
  final Value<int> sizeBytes;
  final Value<int> expiresAtEpochMs;
  final Value<int> hopsLeft;
  final Value<int> copiesLeft;
  final Value<int> priority;
  final Value<int> firstSeenAtEpochMs;
  final Value<bool> isOwnMessage;
  final Value<int> rowid;
  const RelayEnvelopesTableCompanion({
    this.msgIdHex = const Value.absent(),
    this.rawBytes = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.expiresAtEpochMs = const Value.absent(),
    this.hopsLeft = const Value.absent(),
    this.copiesLeft = const Value.absent(),
    this.priority = const Value.absent(),
    this.firstSeenAtEpochMs = const Value.absent(),
    this.isOwnMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RelayEnvelopesTableCompanion.insert({
    required String msgIdHex,
    required Uint8List rawBytes,
    required int sizeBytes,
    required int expiresAtEpochMs,
    required int hopsLeft,
    required int copiesLeft,
    required int priority,
    required int firstSeenAtEpochMs,
    this.isOwnMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : msgIdHex = Value(msgIdHex),
       rawBytes = Value(rawBytes),
       sizeBytes = Value(sizeBytes),
       expiresAtEpochMs = Value(expiresAtEpochMs),
       hopsLeft = Value(hopsLeft),
       copiesLeft = Value(copiesLeft),
       priority = Value(priority),
       firstSeenAtEpochMs = Value(firstSeenAtEpochMs);
  static Insertable<RelayEnvelopeRow> custom({
    Expression<String>? msgIdHex,
    Expression<Uint8List>? rawBytes,
    Expression<int>? sizeBytes,
    Expression<int>? expiresAtEpochMs,
    Expression<int>? hopsLeft,
    Expression<int>? copiesLeft,
    Expression<int>? priority,
    Expression<int>? firstSeenAtEpochMs,
    Expression<bool>? isOwnMessage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (msgIdHex != null) 'msg_id_hex': msgIdHex,
      if (rawBytes != null) 'raw_bytes': rawBytes,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (expiresAtEpochMs != null) 'expires_at_epoch_ms': expiresAtEpochMs,
      if (hopsLeft != null) 'hops_left': hopsLeft,
      if (copiesLeft != null) 'copies_left': copiesLeft,
      if (priority != null) 'priority': priority,
      if (firstSeenAtEpochMs != null)
        'first_seen_at_epoch_ms': firstSeenAtEpochMs,
      if (isOwnMessage != null) 'is_own_message': isOwnMessage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RelayEnvelopesTableCompanion copyWith({
    Value<String>? msgIdHex,
    Value<Uint8List>? rawBytes,
    Value<int>? sizeBytes,
    Value<int>? expiresAtEpochMs,
    Value<int>? hopsLeft,
    Value<int>? copiesLeft,
    Value<int>? priority,
    Value<int>? firstSeenAtEpochMs,
    Value<bool>? isOwnMessage,
    Value<int>? rowid,
  }) {
    return RelayEnvelopesTableCompanion(
      msgIdHex: msgIdHex ?? this.msgIdHex,
      rawBytes: rawBytes ?? this.rawBytes,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
      hopsLeft: hopsLeft ?? this.hopsLeft,
      copiesLeft: copiesLeft ?? this.copiesLeft,
      priority: priority ?? this.priority,
      firstSeenAtEpochMs: firstSeenAtEpochMs ?? this.firstSeenAtEpochMs,
      isOwnMessage: isOwnMessage ?? this.isOwnMessage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (msgIdHex.present) {
      map['msg_id_hex'] = Variable<String>(msgIdHex.value);
    }
    if (rawBytes.present) {
      map['raw_bytes'] = Variable<Uint8List>(rawBytes.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (expiresAtEpochMs.present) {
      map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs.value);
    }
    if (hopsLeft.present) {
      map['hops_left'] = Variable<int>(hopsLeft.value);
    }
    if (copiesLeft.present) {
      map['copies_left'] = Variable<int>(copiesLeft.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (firstSeenAtEpochMs.present) {
      map['first_seen_at_epoch_ms'] = Variable<int>(firstSeenAtEpochMs.value);
    }
    if (isOwnMessage.present) {
      map['is_own_message'] = Variable<bool>(isOwnMessage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RelayEnvelopesTableCompanion(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('rawBytes: $rawBytes, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('hopsLeft: $hopsLeft, ')
          ..write('copiesLeft: $copiesLeft, ')
          ..write('priority: $priority, ')
          ..write('firstSeenAtEpochMs: $firstSeenAtEpochMs, ')
          ..write('isOwnMessage: $isOwnMessage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeenIdsTableTable extends SeenIdsTable
    with TableInfo<$SeenIdsTableTable, SeenIdRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeenIdsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _msgIdHexMeta = const VerificationMeta(
    'msgIdHex',
  );
  @override
  late final GeneratedColumn<String> msgIdHex = GeneratedColumn<String>(
    'msg_id_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtEpochMsMeta = const VerificationMeta(
    'expiresAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtEpochMs = GeneratedColumn<int>(
    'expires_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [msgIdHex, expiresAtEpochMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seen_ids';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeenIdRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('msg_id_hex')) {
      context.handle(
        _msgIdHexMeta,
        msgIdHex.isAcceptableOrUnknown(data['msg_id_hex']!, _msgIdHexMeta),
      );
    } else if (isInserting) {
      context.missing(_msgIdHexMeta);
    }
    if (data.containsKey('expires_at_epoch_ms')) {
      context.handle(
        _expiresAtEpochMsMeta,
        expiresAtEpochMs.isAcceptableOrUnknown(
          data['expires_at_epoch_ms']!,
          _expiresAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtEpochMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {msgIdHex};
  @override
  SeenIdRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenIdRow(
      msgIdHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}msg_id_hex'],
      )!,
      expiresAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_epoch_ms'],
      )!,
    );
  }

  @override
  $SeenIdsTableTable createAlias(String alias) {
    return $SeenIdsTableTable(attachedDatabase, alias);
  }
}

class SeenIdRow extends DataClass implements Insertable<SeenIdRow> {
  final String msgIdHex;
  final int expiresAtEpochMs;
  const SeenIdRow({required this.msgIdHex, required this.expiresAtEpochMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['msg_id_hex'] = Variable<String>(msgIdHex);
    map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs);
    return map;
  }

  SeenIdsTableCompanion toCompanion(bool nullToAbsent) {
    return SeenIdsTableCompanion(
      msgIdHex: Value(msgIdHex),
      expiresAtEpochMs: Value(expiresAtEpochMs),
    );
  }

  factory SeenIdRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenIdRow(
      msgIdHex: serializer.fromJson<String>(json['msgIdHex']),
      expiresAtEpochMs: serializer.fromJson<int>(json['expiresAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'msgIdHex': serializer.toJson<String>(msgIdHex),
      'expiresAtEpochMs': serializer.toJson<int>(expiresAtEpochMs),
    };
  }

  SeenIdRow copyWith({String? msgIdHex, int? expiresAtEpochMs}) => SeenIdRow(
    msgIdHex: msgIdHex ?? this.msgIdHex,
    expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
  );
  SeenIdRow copyWithCompanion(SeenIdsTableCompanion data) {
    return SeenIdRow(
      msgIdHex: data.msgIdHex.present ? data.msgIdHex.value : this.msgIdHex,
      expiresAtEpochMs: data.expiresAtEpochMs.present
          ? data.expiresAtEpochMs.value
          : this.expiresAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenIdRow(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(msgIdHex, expiresAtEpochMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeenIdRow &&
          other.msgIdHex == this.msgIdHex &&
          other.expiresAtEpochMs == this.expiresAtEpochMs);
}

class SeenIdsTableCompanion extends UpdateCompanion<SeenIdRow> {
  final Value<String> msgIdHex;
  final Value<int> expiresAtEpochMs;
  final Value<int> rowid;
  const SeenIdsTableCompanion({
    this.msgIdHex = const Value.absent(),
    this.expiresAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeenIdsTableCompanion.insert({
    required String msgIdHex,
    required int expiresAtEpochMs,
    this.rowid = const Value.absent(),
  }) : msgIdHex = Value(msgIdHex),
       expiresAtEpochMs = Value(expiresAtEpochMs);
  static Insertable<SeenIdRow> custom({
    Expression<String>? msgIdHex,
    Expression<int>? expiresAtEpochMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (msgIdHex != null) 'msg_id_hex': msgIdHex,
      if (expiresAtEpochMs != null) 'expires_at_epoch_ms': expiresAtEpochMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeenIdsTableCompanion copyWith({
    Value<String>? msgIdHex,
    Value<int>? expiresAtEpochMs,
    Value<int>? rowid,
  }) {
    return SeenIdsTableCompanion(
      msgIdHex: msgIdHex ?? this.msgIdHex,
      expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (msgIdHex.present) {
      map['msg_id_hex'] = Variable<String>(msgIdHex.value);
    }
    if (expiresAtEpochMs.present) {
      map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeenIdsTableCompanion(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTableTable extends OutboxTable
    with TableInfo<$OutboxTableTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _msgIdHexMeta = const VerificationMeta(
    'msgIdHex',
  );
  @override
  late final GeneratedColumn<String> msgIdHex = GeneratedColumn<String>(
    'msg_id_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recipientPublicKeyHexMeta =
      const VerificationMeta('recipientPublicKeyHex');
  @override
  late final GeneratedColumn<String> recipientPublicKeyHex =
      GeneratedColumn<String>(
        'recipient_public_key_hex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtEpochMsMeta = const VerificationMeta(
    'createdAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> createdAtEpochMs = GeneratedColumn<int>(
    'created_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtEpochMsMeta = const VerificationMeta(
    'expiresAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtEpochMs = GeneratedColumn<int>(
    'expires_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAttemptAtEpochMsMeta =
      const VerificationMeta('lastAttemptAtEpochMs');
  @override
  late final GeneratedColumn<int> lastAttemptAtEpochMs = GeneratedColumn<int>(
    'last_attempt_at_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    msgIdHex,
    conversationId,
    recipientPublicKeyHex,
    status,
    createdAtEpochMs,
    expiresAtEpochMs,
    lastAttemptAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('msg_id_hex')) {
      context.handle(
        _msgIdHexMeta,
        msgIdHex.isAcceptableOrUnknown(data['msg_id_hex']!, _msgIdHexMeta),
      );
    } else if (isInserting) {
      context.missing(_msgIdHexMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('recipient_public_key_hex')) {
      context.handle(
        _recipientPublicKeyHexMeta,
        recipientPublicKeyHex.isAcceptableOrUnknown(
          data['recipient_public_key_hex']!,
          _recipientPublicKeyHexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recipientPublicKeyHexMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at_epoch_ms')) {
      context.handle(
        _createdAtEpochMsMeta,
        createdAtEpochMs.isAcceptableOrUnknown(
          data['created_at_epoch_ms']!,
          _createdAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtEpochMsMeta);
    }
    if (data.containsKey('expires_at_epoch_ms')) {
      context.handle(
        _expiresAtEpochMsMeta,
        expiresAtEpochMs.isAcceptableOrUnknown(
          data['expires_at_epoch_ms']!,
          _expiresAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtEpochMsMeta);
    }
    if (data.containsKey('last_attempt_at_epoch_ms')) {
      context.handle(
        _lastAttemptAtEpochMsMeta,
        lastAttemptAtEpochMs.isAcceptableOrUnknown(
          data['last_attempt_at_epoch_ms']!,
          _lastAttemptAtEpochMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {msgIdHex};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      msgIdHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}msg_id_hex'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      recipientPublicKeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipient_public_key_hex'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_epoch_ms'],
      )!,
      expiresAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_epoch_ms'],
      )!,
      lastAttemptAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_attempt_at_epoch_ms'],
      ),
    );
  }

  @override
  $OutboxTableTable createAlias(String alias) {
    return $OutboxTableTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final String msgIdHex;
  final String conversationId;
  final String recipientPublicKeyHex;
  final String status;
  final int createdAtEpochMs;
  final int expiresAtEpochMs;
  final int? lastAttemptAtEpochMs;
  const OutboxRow({
    required this.msgIdHex,
    required this.conversationId,
    required this.recipientPublicKeyHex,
    required this.status,
    required this.createdAtEpochMs,
    required this.expiresAtEpochMs,
    this.lastAttemptAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['msg_id_hex'] = Variable<String>(msgIdHex);
    map['conversation_id'] = Variable<String>(conversationId);
    map['recipient_public_key_hex'] = Variable<String>(recipientPublicKeyHex);
    map['status'] = Variable<String>(status);
    map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs);
    map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs);
    if (!nullToAbsent || lastAttemptAtEpochMs != null) {
      map['last_attempt_at_epoch_ms'] = Variable<int>(lastAttemptAtEpochMs);
    }
    return map;
  }

  OutboxTableCompanion toCompanion(bool nullToAbsent) {
    return OutboxTableCompanion(
      msgIdHex: Value(msgIdHex),
      conversationId: Value(conversationId),
      recipientPublicKeyHex: Value(recipientPublicKeyHex),
      status: Value(status),
      createdAtEpochMs: Value(createdAtEpochMs),
      expiresAtEpochMs: Value(expiresAtEpochMs),
      lastAttemptAtEpochMs: lastAttemptAtEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptAtEpochMs),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      msgIdHex: serializer.fromJson<String>(json['msgIdHex']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      recipientPublicKeyHex: serializer.fromJson<String>(
        json['recipientPublicKeyHex'],
      ),
      status: serializer.fromJson<String>(json['status']),
      createdAtEpochMs: serializer.fromJson<int>(json['createdAtEpochMs']),
      expiresAtEpochMs: serializer.fromJson<int>(json['expiresAtEpochMs']),
      lastAttemptAtEpochMs: serializer.fromJson<int?>(
        json['lastAttemptAtEpochMs'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'msgIdHex': serializer.toJson<String>(msgIdHex),
      'conversationId': serializer.toJson<String>(conversationId),
      'recipientPublicKeyHex': serializer.toJson<String>(recipientPublicKeyHex),
      'status': serializer.toJson<String>(status),
      'createdAtEpochMs': serializer.toJson<int>(createdAtEpochMs),
      'expiresAtEpochMs': serializer.toJson<int>(expiresAtEpochMs),
      'lastAttemptAtEpochMs': serializer.toJson<int?>(lastAttemptAtEpochMs),
    };
  }

  OutboxRow copyWith({
    String? msgIdHex,
    String? conversationId,
    String? recipientPublicKeyHex,
    String? status,
    int? createdAtEpochMs,
    int? expiresAtEpochMs,
    Value<int?> lastAttemptAtEpochMs = const Value.absent(),
  }) => OutboxRow(
    msgIdHex: msgIdHex ?? this.msgIdHex,
    conversationId: conversationId ?? this.conversationId,
    recipientPublicKeyHex: recipientPublicKeyHex ?? this.recipientPublicKeyHex,
    status: status ?? this.status,
    createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
    expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
    lastAttemptAtEpochMs: lastAttemptAtEpochMs.present
        ? lastAttemptAtEpochMs.value
        : this.lastAttemptAtEpochMs,
  );
  OutboxRow copyWithCompanion(OutboxTableCompanion data) {
    return OutboxRow(
      msgIdHex: data.msgIdHex.present ? data.msgIdHex.value : this.msgIdHex,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      recipientPublicKeyHex: data.recipientPublicKeyHex.present
          ? data.recipientPublicKeyHex.value
          : this.recipientPublicKeyHex,
      status: data.status.present ? data.status.value : this.status,
      createdAtEpochMs: data.createdAtEpochMs.present
          ? data.createdAtEpochMs.value
          : this.createdAtEpochMs,
      expiresAtEpochMs: data.expiresAtEpochMs.present
          ? data.expiresAtEpochMs.value
          : this.expiresAtEpochMs,
      lastAttemptAtEpochMs: data.lastAttemptAtEpochMs.present
          ? data.lastAttemptAtEpochMs.value
          : this.lastAttemptAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('conversationId: $conversationId, ')
          ..write('recipientPublicKeyHex: $recipientPublicKeyHex, ')
          ..write('status: $status, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('lastAttemptAtEpochMs: $lastAttemptAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    msgIdHex,
    conversationId,
    recipientPublicKeyHex,
    status,
    createdAtEpochMs,
    expiresAtEpochMs,
    lastAttemptAtEpochMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.msgIdHex == this.msgIdHex &&
          other.conversationId == this.conversationId &&
          other.recipientPublicKeyHex == this.recipientPublicKeyHex &&
          other.status == this.status &&
          other.createdAtEpochMs == this.createdAtEpochMs &&
          other.expiresAtEpochMs == this.expiresAtEpochMs &&
          other.lastAttemptAtEpochMs == this.lastAttemptAtEpochMs);
}

class OutboxTableCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> msgIdHex;
  final Value<String> conversationId;
  final Value<String> recipientPublicKeyHex;
  final Value<String> status;
  final Value<int> createdAtEpochMs;
  final Value<int> expiresAtEpochMs;
  final Value<int?> lastAttemptAtEpochMs;
  final Value<int> rowid;
  const OutboxTableCompanion({
    this.msgIdHex = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.recipientPublicKeyHex = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAtEpochMs = const Value.absent(),
    this.expiresAtEpochMs = const Value.absent(),
    this.lastAttemptAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxTableCompanion.insert({
    required String msgIdHex,
    required String conversationId,
    required String recipientPublicKeyHex,
    required String status,
    required int createdAtEpochMs,
    required int expiresAtEpochMs,
    this.lastAttemptAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : msgIdHex = Value(msgIdHex),
       conversationId = Value(conversationId),
       recipientPublicKeyHex = Value(recipientPublicKeyHex),
       status = Value(status),
       createdAtEpochMs = Value(createdAtEpochMs),
       expiresAtEpochMs = Value(expiresAtEpochMs);
  static Insertable<OutboxRow> custom({
    Expression<String>? msgIdHex,
    Expression<String>? conversationId,
    Expression<String>? recipientPublicKeyHex,
    Expression<String>? status,
    Expression<int>? createdAtEpochMs,
    Expression<int>? expiresAtEpochMs,
    Expression<int>? lastAttemptAtEpochMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (msgIdHex != null) 'msg_id_hex': msgIdHex,
      if (conversationId != null) 'conversation_id': conversationId,
      if (recipientPublicKeyHex != null)
        'recipient_public_key_hex': recipientPublicKeyHex,
      if (status != null) 'status': status,
      if (createdAtEpochMs != null) 'created_at_epoch_ms': createdAtEpochMs,
      if (expiresAtEpochMs != null) 'expires_at_epoch_ms': expiresAtEpochMs,
      if (lastAttemptAtEpochMs != null)
        'last_attempt_at_epoch_ms': lastAttemptAtEpochMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxTableCompanion copyWith({
    Value<String>? msgIdHex,
    Value<String>? conversationId,
    Value<String>? recipientPublicKeyHex,
    Value<String>? status,
    Value<int>? createdAtEpochMs,
    Value<int>? expiresAtEpochMs,
    Value<int?>? lastAttemptAtEpochMs,
    Value<int>? rowid,
  }) {
    return OutboxTableCompanion(
      msgIdHex: msgIdHex ?? this.msgIdHex,
      conversationId: conversationId ?? this.conversationId,
      recipientPublicKeyHex:
          recipientPublicKeyHex ?? this.recipientPublicKeyHex,
      status: status ?? this.status,
      createdAtEpochMs: createdAtEpochMs ?? this.createdAtEpochMs,
      expiresAtEpochMs: expiresAtEpochMs ?? this.expiresAtEpochMs,
      lastAttemptAtEpochMs: lastAttemptAtEpochMs ?? this.lastAttemptAtEpochMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (msgIdHex.present) {
      map['msg_id_hex'] = Variable<String>(msgIdHex.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (recipientPublicKeyHex.present) {
      map['recipient_public_key_hex'] = Variable<String>(
        recipientPublicKeyHex.value,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAtEpochMs.present) {
      map['created_at_epoch_ms'] = Variable<int>(createdAtEpochMs.value);
    }
    if (expiresAtEpochMs.present) {
      map['expires_at_epoch_ms'] = Variable<int>(expiresAtEpochMs.value);
    }
    if (lastAttemptAtEpochMs.present) {
      map['last_attempt_at_epoch_ms'] = Variable<int>(
        lastAttemptAtEpochMs.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxTableCompanion(')
          ..write('msgIdHex: $msgIdHex, ')
          ..write('conversationId: $conversationId, ')
          ..write('recipientPublicKeyHex: $recipientPublicKeyHex, ')
          ..write('status: $status, ')
          ..write('createdAtEpochMs: $createdAtEpochMs, ')
          ..write('expiresAtEpochMs: $expiresAtEpochMs, ')
          ..write('lastAttemptAtEpochMs: $lastAttemptAtEpochMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeerStatsTableTable extends PeerStatsTable
    with TableInfo<$PeerStatsTableTable, PeerStatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeerStatsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ephemeralNodeIdMeta = const VerificationMeta(
    'ephemeralNodeId',
  );
  @override
  late final GeneratedColumn<String> ephemeralNodeId = GeneratedColumn<String>(
    'ephemeral_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSeenAtEpochMsMeta = const VerificationMeta(
    'lastSeenAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> lastSeenAtEpochMs = GeneratedColumn<int>(
    'last_seen_at_epoch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesSentMeta = const VerificationMeta(
    'bytesSent',
  );
  @override
  late final GeneratedColumn<int> bytesSent = GeneratedColumn<int>(
    'bytes_sent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bytesReceivedMeta = const VerificationMeta(
    'bytesReceived',
  );
  @override
  late final GeneratedColumn<int> bytesReceived = GeneratedColumn<int>(
    'bytes_received',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _envelopesRelayedMeta = const VerificationMeta(
    'envelopesRelayed',
  );
  @override
  late final GeneratedColumn<int> envelopesRelayed = GeneratedColumn<int>(
    'envelopes_relayed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _misbehaviorScoreMeta = const VerificationMeta(
    'misbehaviorScore',
  );
  @override
  late final GeneratedColumn<int> misbehaviorScore = GeneratedColumn<int>(
    'misbehavior_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ephemeralNodeId,
    lastSeenAtEpochMs,
    bytesSent,
    bytesReceived,
    envelopesRelayed,
    misbehaviorScore,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'peer_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeerStatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ephemeral_node_id')) {
      context.handle(
        _ephemeralNodeIdMeta,
        ephemeralNodeId.isAcceptableOrUnknown(
          data['ephemeral_node_id']!,
          _ephemeralNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ephemeralNodeIdMeta);
    }
    if (data.containsKey('last_seen_at_epoch_ms')) {
      context.handle(
        _lastSeenAtEpochMsMeta,
        lastSeenAtEpochMs.isAcceptableOrUnknown(
          data['last_seen_at_epoch_ms']!,
          _lastSeenAtEpochMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastSeenAtEpochMsMeta);
    }
    if (data.containsKey('bytes_sent')) {
      context.handle(
        _bytesSentMeta,
        bytesSent.isAcceptableOrUnknown(data['bytes_sent']!, _bytesSentMeta),
      );
    }
    if (data.containsKey('bytes_received')) {
      context.handle(
        _bytesReceivedMeta,
        bytesReceived.isAcceptableOrUnknown(
          data['bytes_received']!,
          _bytesReceivedMeta,
        ),
      );
    }
    if (data.containsKey('envelopes_relayed')) {
      context.handle(
        _envelopesRelayedMeta,
        envelopesRelayed.isAcceptableOrUnknown(
          data['envelopes_relayed']!,
          _envelopesRelayedMeta,
        ),
      );
    }
    if (data.containsKey('misbehavior_score')) {
      context.handle(
        _misbehaviorScoreMeta,
        misbehaviorScore.isAcceptableOrUnknown(
          data['misbehavior_score']!,
          _misbehaviorScoreMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ephemeralNodeId};
  @override
  PeerStatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeerStatRow(
      ephemeralNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ephemeral_node_id'],
      )!,
      lastSeenAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_at_epoch_ms'],
      )!,
      bytesSent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_sent'],
      )!,
      bytesReceived: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_received'],
      )!,
      envelopesRelayed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}envelopes_relayed'],
      )!,
      misbehaviorScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}misbehavior_score'],
      )!,
    );
  }

  @override
  $PeerStatsTableTable createAlias(String alias) {
    return $PeerStatsTableTable(attachedDatabase, alias);
  }
}

class PeerStatRow extends DataClass implements Insertable<PeerStatRow> {
  final String ephemeralNodeId;
  final int lastSeenAtEpochMs;
  final int bytesSent;
  final int bytesReceived;
  final int envelopesRelayed;
  final int misbehaviorScore;
  const PeerStatRow({
    required this.ephemeralNodeId,
    required this.lastSeenAtEpochMs,
    required this.bytesSent,
    required this.bytesReceived,
    required this.envelopesRelayed,
    required this.misbehaviorScore,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ephemeral_node_id'] = Variable<String>(ephemeralNodeId);
    map['last_seen_at_epoch_ms'] = Variable<int>(lastSeenAtEpochMs);
    map['bytes_sent'] = Variable<int>(bytesSent);
    map['bytes_received'] = Variable<int>(bytesReceived);
    map['envelopes_relayed'] = Variable<int>(envelopesRelayed);
    map['misbehavior_score'] = Variable<int>(misbehaviorScore);
    return map;
  }

  PeerStatsTableCompanion toCompanion(bool nullToAbsent) {
    return PeerStatsTableCompanion(
      ephemeralNodeId: Value(ephemeralNodeId),
      lastSeenAtEpochMs: Value(lastSeenAtEpochMs),
      bytesSent: Value(bytesSent),
      bytesReceived: Value(bytesReceived),
      envelopesRelayed: Value(envelopesRelayed),
      misbehaviorScore: Value(misbehaviorScore),
    );
  }

  factory PeerStatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeerStatRow(
      ephemeralNodeId: serializer.fromJson<String>(json['ephemeralNodeId']),
      lastSeenAtEpochMs: serializer.fromJson<int>(json['lastSeenAtEpochMs']),
      bytesSent: serializer.fromJson<int>(json['bytesSent']),
      bytesReceived: serializer.fromJson<int>(json['bytesReceived']),
      envelopesRelayed: serializer.fromJson<int>(json['envelopesRelayed']),
      misbehaviorScore: serializer.fromJson<int>(json['misbehaviorScore']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ephemeralNodeId': serializer.toJson<String>(ephemeralNodeId),
      'lastSeenAtEpochMs': serializer.toJson<int>(lastSeenAtEpochMs),
      'bytesSent': serializer.toJson<int>(bytesSent),
      'bytesReceived': serializer.toJson<int>(bytesReceived),
      'envelopesRelayed': serializer.toJson<int>(envelopesRelayed),
      'misbehaviorScore': serializer.toJson<int>(misbehaviorScore),
    };
  }

  PeerStatRow copyWith({
    String? ephemeralNodeId,
    int? lastSeenAtEpochMs,
    int? bytesSent,
    int? bytesReceived,
    int? envelopesRelayed,
    int? misbehaviorScore,
  }) => PeerStatRow(
    ephemeralNodeId: ephemeralNodeId ?? this.ephemeralNodeId,
    lastSeenAtEpochMs: lastSeenAtEpochMs ?? this.lastSeenAtEpochMs,
    bytesSent: bytesSent ?? this.bytesSent,
    bytesReceived: bytesReceived ?? this.bytesReceived,
    envelopesRelayed: envelopesRelayed ?? this.envelopesRelayed,
    misbehaviorScore: misbehaviorScore ?? this.misbehaviorScore,
  );
  PeerStatRow copyWithCompanion(PeerStatsTableCompanion data) {
    return PeerStatRow(
      ephemeralNodeId: data.ephemeralNodeId.present
          ? data.ephemeralNodeId.value
          : this.ephemeralNodeId,
      lastSeenAtEpochMs: data.lastSeenAtEpochMs.present
          ? data.lastSeenAtEpochMs.value
          : this.lastSeenAtEpochMs,
      bytesSent: data.bytesSent.present ? data.bytesSent.value : this.bytesSent,
      bytesReceived: data.bytesReceived.present
          ? data.bytesReceived.value
          : this.bytesReceived,
      envelopesRelayed: data.envelopesRelayed.present
          ? data.envelopesRelayed.value
          : this.envelopesRelayed,
      misbehaviorScore: data.misbehaviorScore.present
          ? data.misbehaviorScore.value
          : this.misbehaviorScore,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeerStatRow(')
          ..write('ephemeralNodeId: $ephemeralNodeId, ')
          ..write('lastSeenAtEpochMs: $lastSeenAtEpochMs, ')
          ..write('bytesSent: $bytesSent, ')
          ..write('bytesReceived: $bytesReceived, ')
          ..write('envelopesRelayed: $envelopesRelayed, ')
          ..write('misbehaviorScore: $misbehaviorScore')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ephemeralNodeId,
    lastSeenAtEpochMs,
    bytesSent,
    bytesReceived,
    envelopesRelayed,
    misbehaviorScore,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeerStatRow &&
          other.ephemeralNodeId == this.ephemeralNodeId &&
          other.lastSeenAtEpochMs == this.lastSeenAtEpochMs &&
          other.bytesSent == this.bytesSent &&
          other.bytesReceived == this.bytesReceived &&
          other.envelopesRelayed == this.envelopesRelayed &&
          other.misbehaviorScore == this.misbehaviorScore);
}

class PeerStatsTableCompanion extends UpdateCompanion<PeerStatRow> {
  final Value<String> ephemeralNodeId;
  final Value<int> lastSeenAtEpochMs;
  final Value<int> bytesSent;
  final Value<int> bytesReceived;
  final Value<int> envelopesRelayed;
  final Value<int> misbehaviorScore;
  final Value<int> rowid;
  const PeerStatsTableCompanion({
    this.ephemeralNodeId = const Value.absent(),
    this.lastSeenAtEpochMs = const Value.absent(),
    this.bytesSent = const Value.absent(),
    this.bytesReceived = const Value.absent(),
    this.envelopesRelayed = const Value.absent(),
    this.misbehaviorScore = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeerStatsTableCompanion.insert({
    required String ephemeralNodeId,
    required int lastSeenAtEpochMs,
    this.bytesSent = const Value.absent(),
    this.bytesReceived = const Value.absent(),
    this.envelopesRelayed = const Value.absent(),
    this.misbehaviorScore = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ephemeralNodeId = Value(ephemeralNodeId),
       lastSeenAtEpochMs = Value(lastSeenAtEpochMs);
  static Insertable<PeerStatRow> custom({
    Expression<String>? ephemeralNodeId,
    Expression<int>? lastSeenAtEpochMs,
    Expression<int>? bytesSent,
    Expression<int>? bytesReceived,
    Expression<int>? envelopesRelayed,
    Expression<int>? misbehaviorScore,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ephemeralNodeId != null) 'ephemeral_node_id': ephemeralNodeId,
      if (lastSeenAtEpochMs != null) 'last_seen_at_epoch_ms': lastSeenAtEpochMs,
      if (bytesSent != null) 'bytes_sent': bytesSent,
      if (bytesReceived != null) 'bytes_received': bytesReceived,
      if (envelopesRelayed != null) 'envelopes_relayed': envelopesRelayed,
      if (misbehaviorScore != null) 'misbehavior_score': misbehaviorScore,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeerStatsTableCompanion copyWith({
    Value<String>? ephemeralNodeId,
    Value<int>? lastSeenAtEpochMs,
    Value<int>? bytesSent,
    Value<int>? bytesReceived,
    Value<int>? envelopesRelayed,
    Value<int>? misbehaviorScore,
    Value<int>? rowid,
  }) {
    return PeerStatsTableCompanion(
      ephemeralNodeId: ephemeralNodeId ?? this.ephemeralNodeId,
      lastSeenAtEpochMs: lastSeenAtEpochMs ?? this.lastSeenAtEpochMs,
      bytesSent: bytesSent ?? this.bytesSent,
      bytesReceived: bytesReceived ?? this.bytesReceived,
      envelopesRelayed: envelopesRelayed ?? this.envelopesRelayed,
      misbehaviorScore: misbehaviorScore ?? this.misbehaviorScore,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ephemeralNodeId.present) {
      map['ephemeral_node_id'] = Variable<String>(ephemeralNodeId.value);
    }
    if (lastSeenAtEpochMs.present) {
      map['last_seen_at_epoch_ms'] = Variable<int>(lastSeenAtEpochMs.value);
    }
    if (bytesSent.present) {
      map['bytes_sent'] = Variable<int>(bytesSent.value);
    }
    if (bytesReceived.present) {
      map['bytes_received'] = Variable<int>(bytesReceived.value);
    }
    if (envelopesRelayed.present) {
      map['envelopes_relayed'] = Variable<int>(envelopesRelayed.value);
    }
    if (misbehaviorScore.present) {
      map['misbehavior_score'] = Variable<int>(misbehaviorScore.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeerStatsTableCompanion(')
          ..write('ephemeralNodeId: $ephemeralNodeId, ')
          ..write('lastSeenAtEpochMs: $lastSeenAtEpochMs, ')
          ..write('bytesSent: $bytesSent, ')
          ..write('bytesReceived: $bytesReceived, ')
          ..write('envelopesRelayed: $envelopesRelayed, ')
          ..write('misbehaviorScore: $misbehaviorScore, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTableTable extends SettingsTable
    with TableInfo<$SettingsTableTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultExpiryHoursMeta =
      const VerificationMeta('defaultExpiryHours');
  @override
  late final GeneratedColumn<int> defaultExpiryHours = GeneratedColumn<int>(
    'default_expiry_hours',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultHopLimitMeta = const VerificationMeta(
    'defaultHopLimit',
  );
  @override
  late final GeneratedColumn<int> defaultHopLimit = GeneratedColumn<int>(
    'default_hop_limit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relayStorageCapBytesMeta =
      const VerificationMeta('relayStorageCapBytes');
  @override
  late final GeneratedColumn<int> relayStorageCapBytes = GeneratedColumn<int>(
    'relay_storage_cap_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relayMaxEnvelopesMeta = const VerificationMeta(
    'relayMaxEnvelopes',
  );
  @override
  late final GeneratedColumn<int> relayMaxEnvelopes = GeneratedColumn<int>(
    'relay_max_envelopes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _powerModeMeta = const VerificationMeta(
    'powerMode',
  );
  @override
  late final GeneratedColumn<String> powerMode = GeneratedColumn<String>(
    'power_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receiptsEnabledByDefaultMeta =
      const VerificationMeta('receiptsEnabledByDefault');
  @override
  late final GeneratedColumn<bool> receiptsEnabledByDefault =
      GeneratedColumn<bool>(
        'receipts_enabled_by_default',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("receipts_enabled_by_default" IN (0, 1))',
        ),
      );
  static const VerificationMeta _appLockEnabledMeta = const VerificationMeta(
    'appLockEnabled',
  );
  @override
  late final GeneratedColumn<bool> appLockEnabled = GeneratedColumn<bool>(
    'app_lock_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("app_lock_enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _localeCodeMeta = const VerificationMeta(
    'localeCode',
  );
  @override
  late final GeneratedColumn<String> localeCode = GeneratedColumn<String>(
    'locale_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _themeModeMeta = const VerificationMeta(
    'themeMode',
  );
  @override
  late final GeneratedColumn<String> themeMode = GeneratedColumn<String>(
    'theme_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dark'),
  );
  static const VerificationMeta _autoStartOnBootMeta = const VerificationMeta(
    'autoStartOnBoot',
  );
  @override
  late final GeneratedColumn<bool> autoStartOnBoot = GeneratedColumn<bool>(
    'auto_start_on_boot',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_start_on_boot" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _featureFlagsJsonMeta = const VerificationMeta(
    'featureFlagsJson',
  );
  @override
  late final GeneratedColumn<String> featureFlagsJson = GeneratedColumn<String>(
    'feature_flags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    defaultExpiryHours,
    defaultHopLimit,
    relayStorageCapBytes,
    relayMaxEnvelopes,
    powerMode,
    receiptsEnabledByDefault,
    appLockEnabled,
    localeCode,
    themeMode,
    autoStartOnBoot,
    featureFlagsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('default_expiry_hours')) {
      context.handle(
        _defaultExpiryHoursMeta,
        defaultExpiryHours.isAcceptableOrUnknown(
          data['default_expiry_hours']!,
          _defaultExpiryHoursMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultExpiryHoursMeta);
    }
    if (data.containsKey('default_hop_limit')) {
      context.handle(
        _defaultHopLimitMeta,
        defaultHopLimit.isAcceptableOrUnknown(
          data['default_hop_limit']!,
          _defaultHopLimitMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultHopLimitMeta);
    }
    if (data.containsKey('relay_storage_cap_bytes')) {
      context.handle(
        _relayStorageCapBytesMeta,
        relayStorageCapBytes.isAcceptableOrUnknown(
          data['relay_storage_cap_bytes']!,
          _relayStorageCapBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relayStorageCapBytesMeta);
    }
    if (data.containsKey('relay_max_envelopes')) {
      context.handle(
        _relayMaxEnvelopesMeta,
        relayMaxEnvelopes.isAcceptableOrUnknown(
          data['relay_max_envelopes']!,
          _relayMaxEnvelopesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relayMaxEnvelopesMeta);
    }
    if (data.containsKey('power_mode')) {
      context.handle(
        _powerModeMeta,
        powerMode.isAcceptableOrUnknown(data['power_mode']!, _powerModeMeta),
      );
    } else if (isInserting) {
      context.missing(_powerModeMeta);
    }
    if (data.containsKey('receipts_enabled_by_default')) {
      context.handle(
        _receiptsEnabledByDefaultMeta,
        receiptsEnabledByDefault.isAcceptableOrUnknown(
          data['receipts_enabled_by_default']!,
          _receiptsEnabledByDefaultMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_receiptsEnabledByDefaultMeta);
    }
    if (data.containsKey('app_lock_enabled')) {
      context.handle(
        _appLockEnabledMeta,
        appLockEnabled.isAcceptableOrUnknown(
          data['app_lock_enabled']!,
          _appLockEnabledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appLockEnabledMeta);
    }
    if (data.containsKey('locale_code')) {
      context.handle(
        _localeCodeMeta,
        localeCode.isAcceptableOrUnknown(data['locale_code']!, _localeCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeCodeMeta);
    }
    if (data.containsKey('theme_mode')) {
      context.handle(
        _themeModeMeta,
        themeMode.isAcceptableOrUnknown(data['theme_mode']!, _themeModeMeta),
      );
    }
    if (data.containsKey('auto_start_on_boot')) {
      context.handle(
        _autoStartOnBootMeta,
        autoStartOnBoot.isAcceptableOrUnknown(
          data['auto_start_on_boot']!,
          _autoStartOnBootMeta,
        ),
      );
    }
    if (data.containsKey('feature_flags_json')) {
      context.handle(
        _featureFlagsJsonMeta,
        featureFlagsJson.isAcceptableOrUnknown(
          data['feature_flags_json']!,
          _featureFlagsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      defaultExpiryHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_expiry_hours'],
      )!,
      defaultHopLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_hop_limit'],
      )!,
      relayStorageCapBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}relay_storage_cap_bytes'],
      )!,
      relayMaxEnvelopes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}relay_max_envelopes'],
      )!,
      powerMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}power_mode'],
      )!,
      receiptsEnabledByDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}receipts_enabled_by_default'],
      )!,
      appLockEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}app_lock_enabled'],
      )!,
      localeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale_code'],
      )!,
      themeMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_mode'],
      )!,
      autoStartOnBoot: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_start_on_boot'],
      )!,
      featureFlagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature_flags_json'],
      )!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final int id;
  final String displayName;
  final int defaultExpiryHours;
  final int defaultHopLimit;
  final int relayStorageCapBytes;
  final int relayMaxEnvelopes;
  final String powerMode;
  final bool receiptsEnabledByDefault;
  final bool appLockEnabled;
  final String localeCode;
  final String themeMode;
  final bool autoStartOnBoot;
  final String featureFlagsJson;
  const SettingsRow({
    required this.id,
    required this.displayName,
    required this.defaultExpiryHours,
    required this.defaultHopLimit,
    required this.relayStorageCapBytes,
    required this.relayMaxEnvelopes,
    required this.powerMode,
    required this.receiptsEnabledByDefault,
    required this.appLockEnabled,
    required this.localeCode,
    required this.themeMode,
    required this.autoStartOnBoot,
    required this.featureFlagsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    map['default_expiry_hours'] = Variable<int>(defaultExpiryHours);
    map['default_hop_limit'] = Variable<int>(defaultHopLimit);
    map['relay_storage_cap_bytes'] = Variable<int>(relayStorageCapBytes);
    map['relay_max_envelopes'] = Variable<int>(relayMaxEnvelopes);
    map['power_mode'] = Variable<String>(powerMode);
    map['receipts_enabled_by_default'] = Variable<bool>(
      receiptsEnabledByDefault,
    );
    map['app_lock_enabled'] = Variable<bool>(appLockEnabled);
    map['locale_code'] = Variable<String>(localeCode);
    map['theme_mode'] = Variable<String>(themeMode);
    map['auto_start_on_boot'] = Variable<bool>(autoStartOnBoot);
    map['feature_flags_json'] = Variable<String>(featureFlagsJson);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(
      id: Value(id),
      displayName: Value(displayName),
      defaultExpiryHours: Value(defaultExpiryHours),
      defaultHopLimit: Value(defaultHopLimit),
      relayStorageCapBytes: Value(relayStorageCapBytes),
      relayMaxEnvelopes: Value(relayMaxEnvelopes),
      powerMode: Value(powerMode),
      receiptsEnabledByDefault: Value(receiptsEnabledByDefault),
      appLockEnabled: Value(appLockEnabled),
      localeCode: Value(localeCode),
      themeMode: Value(themeMode),
      autoStartOnBoot: Value(autoStartOnBoot),
      featureFlagsJson: Value(featureFlagsJson),
    );
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      defaultExpiryHours: serializer.fromJson<int>(json['defaultExpiryHours']),
      defaultHopLimit: serializer.fromJson<int>(json['defaultHopLimit']),
      relayStorageCapBytes: serializer.fromJson<int>(
        json['relayStorageCapBytes'],
      ),
      relayMaxEnvelopes: serializer.fromJson<int>(json['relayMaxEnvelopes']),
      powerMode: serializer.fromJson<String>(json['powerMode']),
      receiptsEnabledByDefault: serializer.fromJson<bool>(
        json['receiptsEnabledByDefault'],
      ),
      appLockEnabled: serializer.fromJson<bool>(json['appLockEnabled']),
      localeCode: serializer.fromJson<String>(json['localeCode']),
      themeMode: serializer.fromJson<String>(json['themeMode']),
      autoStartOnBoot: serializer.fromJson<bool>(json['autoStartOnBoot']),
      featureFlagsJson: serializer.fromJson<String>(json['featureFlagsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'defaultExpiryHours': serializer.toJson<int>(defaultExpiryHours),
      'defaultHopLimit': serializer.toJson<int>(defaultHopLimit),
      'relayStorageCapBytes': serializer.toJson<int>(relayStorageCapBytes),
      'relayMaxEnvelopes': serializer.toJson<int>(relayMaxEnvelopes),
      'powerMode': serializer.toJson<String>(powerMode),
      'receiptsEnabledByDefault': serializer.toJson<bool>(
        receiptsEnabledByDefault,
      ),
      'appLockEnabled': serializer.toJson<bool>(appLockEnabled),
      'localeCode': serializer.toJson<String>(localeCode),
      'themeMode': serializer.toJson<String>(themeMode),
      'autoStartOnBoot': serializer.toJson<bool>(autoStartOnBoot),
      'featureFlagsJson': serializer.toJson<String>(featureFlagsJson),
    };
  }

  SettingsRow copyWith({
    int? id,
    String? displayName,
    int? defaultExpiryHours,
    int? defaultHopLimit,
    int? relayStorageCapBytes,
    int? relayMaxEnvelopes,
    String? powerMode,
    bool? receiptsEnabledByDefault,
    bool? appLockEnabled,
    String? localeCode,
    String? themeMode,
    bool? autoStartOnBoot,
    String? featureFlagsJson,
  }) => SettingsRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    defaultExpiryHours: defaultExpiryHours ?? this.defaultExpiryHours,
    defaultHopLimit: defaultHopLimit ?? this.defaultHopLimit,
    relayStorageCapBytes: relayStorageCapBytes ?? this.relayStorageCapBytes,
    relayMaxEnvelopes: relayMaxEnvelopes ?? this.relayMaxEnvelopes,
    powerMode: powerMode ?? this.powerMode,
    receiptsEnabledByDefault:
        receiptsEnabledByDefault ?? this.receiptsEnabledByDefault,
    appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    localeCode: localeCode ?? this.localeCode,
    themeMode: themeMode ?? this.themeMode,
    autoStartOnBoot: autoStartOnBoot ?? this.autoStartOnBoot,
    featureFlagsJson: featureFlagsJson ?? this.featureFlagsJson,
  );
  SettingsRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      defaultExpiryHours: data.defaultExpiryHours.present
          ? data.defaultExpiryHours.value
          : this.defaultExpiryHours,
      defaultHopLimit: data.defaultHopLimit.present
          ? data.defaultHopLimit.value
          : this.defaultHopLimit,
      relayStorageCapBytes: data.relayStorageCapBytes.present
          ? data.relayStorageCapBytes.value
          : this.relayStorageCapBytes,
      relayMaxEnvelopes: data.relayMaxEnvelopes.present
          ? data.relayMaxEnvelopes.value
          : this.relayMaxEnvelopes,
      powerMode: data.powerMode.present ? data.powerMode.value : this.powerMode,
      receiptsEnabledByDefault: data.receiptsEnabledByDefault.present
          ? data.receiptsEnabledByDefault.value
          : this.receiptsEnabledByDefault,
      appLockEnabled: data.appLockEnabled.present
          ? data.appLockEnabled.value
          : this.appLockEnabled,
      localeCode: data.localeCode.present
          ? data.localeCode.value
          : this.localeCode,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      autoStartOnBoot: data.autoStartOnBoot.present
          ? data.autoStartOnBoot.value
          : this.autoStartOnBoot,
      featureFlagsJson: data.featureFlagsJson.present
          ? data.featureFlagsJson.value
          : this.featureFlagsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('defaultExpiryHours: $defaultExpiryHours, ')
          ..write('defaultHopLimit: $defaultHopLimit, ')
          ..write('relayStorageCapBytes: $relayStorageCapBytes, ')
          ..write('relayMaxEnvelopes: $relayMaxEnvelopes, ')
          ..write('powerMode: $powerMode, ')
          ..write('receiptsEnabledByDefault: $receiptsEnabledByDefault, ')
          ..write('appLockEnabled: $appLockEnabled, ')
          ..write('localeCode: $localeCode, ')
          ..write('themeMode: $themeMode, ')
          ..write('autoStartOnBoot: $autoStartOnBoot, ')
          ..write('featureFlagsJson: $featureFlagsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    defaultExpiryHours,
    defaultHopLimit,
    relayStorageCapBytes,
    relayMaxEnvelopes,
    powerMode,
    receiptsEnabledByDefault,
    appLockEnabled,
    localeCode,
    themeMode,
    autoStartOnBoot,
    featureFlagsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.defaultExpiryHours == this.defaultExpiryHours &&
          other.defaultHopLimit == this.defaultHopLimit &&
          other.relayStorageCapBytes == this.relayStorageCapBytes &&
          other.relayMaxEnvelopes == this.relayMaxEnvelopes &&
          other.powerMode == this.powerMode &&
          other.receiptsEnabledByDefault == this.receiptsEnabledByDefault &&
          other.appLockEnabled == this.appLockEnabled &&
          other.localeCode == this.localeCode &&
          other.themeMode == this.themeMode &&
          other.autoStartOnBoot == this.autoStartOnBoot &&
          other.featureFlagsJson == this.featureFlagsJson);
}

class SettingsTableCompanion extends UpdateCompanion<SettingsRow> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<int> defaultExpiryHours;
  final Value<int> defaultHopLimit;
  final Value<int> relayStorageCapBytes;
  final Value<int> relayMaxEnvelopes;
  final Value<String> powerMode;
  final Value<bool> receiptsEnabledByDefault;
  final Value<bool> appLockEnabled;
  final Value<String> localeCode;
  final Value<String> themeMode;
  final Value<bool> autoStartOnBoot;
  final Value<String> featureFlagsJson;
  const SettingsTableCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.defaultExpiryHours = const Value.absent(),
    this.defaultHopLimit = const Value.absent(),
    this.relayStorageCapBytes = const Value.absent(),
    this.relayMaxEnvelopes = const Value.absent(),
    this.powerMode = const Value.absent(),
    this.receiptsEnabledByDefault = const Value.absent(),
    this.appLockEnabled = const Value.absent(),
    this.localeCode = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.autoStartOnBoot = const Value.absent(),
    this.featureFlagsJson = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required String displayName,
    required int defaultExpiryHours,
    required int defaultHopLimit,
    required int relayStorageCapBytes,
    required int relayMaxEnvelopes,
    required String powerMode,
    required bool receiptsEnabledByDefault,
    required bool appLockEnabled,
    required String localeCode,
    this.themeMode = const Value.absent(),
    this.autoStartOnBoot = const Value.absent(),
    this.featureFlagsJson = const Value.absent(),
  }) : displayName = Value(displayName),
       defaultExpiryHours = Value(defaultExpiryHours),
       defaultHopLimit = Value(defaultHopLimit),
       relayStorageCapBytes = Value(relayStorageCapBytes),
       relayMaxEnvelopes = Value(relayMaxEnvelopes),
       powerMode = Value(powerMode),
       receiptsEnabledByDefault = Value(receiptsEnabledByDefault),
       appLockEnabled = Value(appLockEnabled),
       localeCode = Value(localeCode);
  static Insertable<SettingsRow> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<int>? defaultExpiryHours,
    Expression<int>? defaultHopLimit,
    Expression<int>? relayStorageCapBytes,
    Expression<int>? relayMaxEnvelopes,
    Expression<String>? powerMode,
    Expression<bool>? receiptsEnabledByDefault,
    Expression<bool>? appLockEnabled,
    Expression<String>? localeCode,
    Expression<String>? themeMode,
    Expression<bool>? autoStartOnBoot,
    Expression<String>? featureFlagsJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (defaultExpiryHours != null)
        'default_expiry_hours': defaultExpiryHours,
      if (defaultHopLimit != null) 'default_hop_limit': defaultHopLimit,
      if (relayStorageCapBytes != null)
        'relay_storage_cap_bytes': relayStorageCapBytes,
      if (relayMaxEnvelopes != null) 'relay_max_envelopes': relayMaxEnvelopes,
      if (powerMode != null) 'power_mode': powerMode,
      if (receiptsEnabledByDefault != null)
        'receipts_enabled_by_default': receiptsEnabledByDefault,
      if (appLockEnabled != null) 'app_lock_enabled': appLockEnabled,
      if (localeCode != null) 'locale_code': localeCode,
      if (themeMode != null) 'theme_mode': themeMode,
      if (autoStartOnBoot != null) 'auto_start_on_boot': autoStartOnBoot,
      if (featureFlagsJson != null) 'feature_flags_json': featureFlagsJson,
    });
  }

  SettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<int>? defaultExpiryHours,
    Value<int>? defaultHopLimit,
    Value<int>? relayStorageCapBytes,
    Value<int>? relayMaxEnvelopes,
    Value<String>? powerMode,
    Value<bool>? receiptsEnabledByDefault,
    Value<bool>? appLockEnabled,
    Value<String>? localeCode,
    Value<String>? themeMode,
    Value<bool>? autoStartOnBoot,
    Value<String>? featureFlagsJson,
  }) {
    return SettingsTableCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      defaultExpiryHours: defaultExpiryHours ?? this.defaultExpiryHours,
      defaultHopLimit: defaultHopLimit ?? this.defaultHopLimit,
      relayStorageCapBytes: relayStorageCapBytes ?? this.relayStorageCapBytes,
      relayMaxEnvelopes: relayMaxEnvelopes ?? this.relayMaxEnvelopes,
      powerMode: powerMode ?? this.powerMode,
      receiptsEnabledByDefault:
          receiptsEnabledByDefault ?? this.receiptsEnabledByDefault,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
      autoStartOnBoot: autoStartOnBoot ?? this.autoStartOnBoot,
      featureFlagsJson: featureFlagsJson ?? this.featureFlagsJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (defaultExpiryHours.present) {
      map['default_expiry_hours'] = Variable<int>(defaultExpiryHours.value);
    }
    if (defaultHopLimit.present) {
      map['default_hop_limit'] = Variable<int>(defaultHopLimit.value);
    }
    if (relayStorageCapBytes.present) {
      map['relay_storage_cap_bytes'] = Variable<int>(
        relayStorageCapBytes.value,
      );
    }
    if (relayMaxEnvelopes.present) {
      map['relay_max_envelopes'] = Variable<int>(relayMaxEnvelopes.value);
    }
    if (powerMode.present) {
      map['power_mode'] = Variable<String>(powerMode.value);
    }
    if (receiptsEnabledByDefault.present) {
      map['receipts_enabled_by_default'] = Variable<bool>(
        receiptsEnabledByDefault.value,
      );
    }
    if (appLockEnabled.present) {
      map['app_lock_enabled'] = Variable<bool>(appLockEnabled.value);
    }
    if (localeCode.present) {
      map['locale_code'] = Variable<String>(localeCode.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(themeMode.value);
    }
    if (autoStartOnBoot.present) {
      map['auto_start_on_boot'] = Variable<bool>(autoStartOnBoot.value);
    }
    if (featureFlagsJson.present) {
      map['feature_flags_json'] = Variable<String>(featureFlagsJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('defaultExpiryHours: $defaultExpiryHours, ')
          ..write('defaultHopLimit: $defaultHopLimit, ')
          ..write('relayStorageCapBytes: $relayStorageCapBytes, ')
          ..write('relayMaxEnvelopes: $relayMaxEnvelopes, ')
          ..write('powerMode: $powerMode, ')
          ..write('receiptsEnabledByDefault: $receiptsEnabledByDefault, ')
          ..write('appLockEnabled: $appLockEnabled, ')
          ..write('localeCode: $localeCode, ')
          ..write('themeMode: $themeMode, ')
          ..write('autoStartOnBoot: $autoStartOnBoot, ')
          ..write('featureFlagsJson: $featureFlagsJson')
          ..write(')'))
        .toString();
  }
}

abstract class _$MeshDatabase extends GeneratedDatabase {
  _$MeshDatabase(QueryExecutor e) : super(e);
  $MeshDatabaseManager get managers => $MeshDatabaseManager(this);
  late final $IdentityTableTable identityTable = $IdentityTableTable(this);
  late final $ContactsTableTable contactsTable = $ContactsTableTable(this);
  late final $ConversationsTableTable conversationsTable =
      $ConversationsTableTable(this);
  late final $MessagesTableTable messagesTable = $MessagesTableTable(this);
  late final $RelayEnvelopesTableTable relayEnvelopesTable =
      $RelayEnvelopesTableTable(this);
  late final $SeenIdsTableTable seenIdsTable = $SeenIdsTableTable(this);
  late final $OutboxTableTable outboxTable = $OutboxTableTable(this);
  late final $PeerStatsTableTable peerStatsTable = $PeerStatsTableTable(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final Index idxContactsSigningPub = Index(
    'idx_contacts_signing_pub',
    'CREATE INDEX idx_contacts_signing_pub ON contacts (signing_public_key_hex)',
  );
  late final Index idxContactsEncryptionPub = Index(
    'idx_contacts_encryption_pub',
    'CREATE INDEX idx_contacts_encryption_pub ON contacts (encryption_public_key_hex)',
  );
  late final Index idxConversationsLastMsg = Index(
    'idx_conversations_last_msg',
    'CREATE INDEX idx_conversations_last_msg ON conversations (last_message_at_epoch_ms)',
  );
  late final Index idxMessagesConvCreated = Index(
    'idx_messages_conv_created',
    'CREATE INDEX idx_messages_conv_created ON messages (conversation_id, created_at_epoch_ms)',
  );
  late final Index idxMessagesExpires = Index(
    'idx_messages_expires',
    'CREATE INDEX idx_messages_expires ON messages (expires_at_epoch_ms)',
  );
  late final Index idxRelayPrioritySeen = Index(
    'idx_relay_priority_seen',
    'CREATE INDEX idx_relay_priority_seen ON relay_envelopes (priority, first_seen_at_epoch_ms)',
  );
  late final Index idxRelayExpires = Index(
    'idx_relay_expires',
    'CREATE INDEX idx_relay_expires ON relay_envelopes (expires_at_epoch_ms)',
  );
  late final Index idxSeenExpires = Index(
    'idx_seen_expires',
    'CREATE INDEX idx_seen_expires ON seen_ids (expires_at_epoch_ms)',
  );
  late final Index idxOutboxStatus = Index(
    'idx_outbox_status',
    'CREATE INDEX idx_outbox_status ON outbox (status)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    identityTable,
    contactsTable,
    conversationsTable,
    messagesTable,
    relayEnvelopesTable,
    seenIdsTable,
    outboxTable,
    peerStatsTable,
    settingsTable,
    idxContactsSigningPub,
    idxContactsEncryptionPub,
    idxConversationsLastMsg,
    idxMessagesConvCreated,
    idxMessagesExpires,
    idxRelayPrioritySeen,
    idxRelayExpires,
    idxSeenExpires,
    idxOutboxStatus,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'contacts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('conversations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conversations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('messages', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$IdentityTableTableCreateCompanionBuilder =
    IdentityTableCompanion Function({
      Value<int> id,
      required String displayName,
      required String signingPublicKeyHex,
      required String encryptionPublicKeyHex,
      required int createdAtEpochMs,
    });
typedef $$IdentityTableTableUpdateCompanionBuilder =
    IdentityTableCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String> signingPublicKeyHex,
      Value<String> encryptionPublicKeyHex,
      Value<int> createdAtEpochMs,
    });

class $$IdentityTableTableFilterComposer
    extends Composer<_$MeshDatabase, $IdentityTableTable> {
  $$IdentityTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IdentityTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $IdentityTableTable> {
  $$IdentityTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IdentityTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $IdentityTableTable> {
  $$IdentityTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => column,
  );
}

class $$IdentityTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $IdentityTableTable,
          IdentityRow,
          $$IdentityTableTableFilterComposer,
          $$IdentityTableTableOrderingComposer,
          $$IdentityTableTableAnnotationComposer,
          $$IdentityTableTableCreateCompanionBuilder,
          $$IdentityTableTableUpdateCompanionBuilder,
          (
            IdentityRow,
            BaseReferences<_$MeshDatabase, $IdentityTableTable, IdentityRow>,
          ),
          IdentityRow,
          PrefetchHooks Function()
        > {
  $$IdentityTableTableTableManager(_$MeshDatabase db, $IdentityTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IdentityTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IdentityTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IdentityTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> signingPublicKeyHex = const Value.absent(),
                Value<String> encryptionPublicKeyHex = const Value.absent(),
                Value<int> createdAtEpochMs = const Value.absent(),
              }) => IdentityTableCompanion(
                id: id,
                displayName: displayName,
                signingPublicKeyHex: signingPublicKeyHex,
                encryptionPublicKeyHex: encryptionPublicKeyHex,
                createdAtEpochMs: createdAtEpochMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String displayName,
                required String signingPublicKeyHex,
                required String encryptionPublicKeyHex,
                required int createdAtEpochMs,
              }) => IdentityTableCompanion.insert(
                id: id,
                displayName: displayName,
                signingPublicKeyHex: signingPublicKeyHex,
                encryptionPublicKeyHex: encryptionPublicKeyHex,
                createdAtEpochMs: createdAtEpochMs,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IdentityTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $IdentityTableTable,
      IdentityRow,
      $$IdentityTableTableFilterComposer,
      $$IdentityTableTableOrderingComposer,
      $$IdentityTableTableAnnotationComposer,
      $$IdentityTableTableCreateCompanionBuilder,
      $$IdentityTableTableUpdateCompanionBuilder,
      (
        IdentityRow,
        BaseReferences<_$MeshDatabase, $IdentityTableTable, IdentityRow>,
      ),
      IdentityRow,
      PrefetchHooks Function()
    >;
typedef $$ContactsTableTableCreateCompanionBuilder =
    ContactsTableCompanion Function({
      required String id,
      required String displayName,
      required String signingPublicKeyHex,
      required String encryptionPublicKeyHex,
      Value<bool> isVerified,
      Value<bool> receiptsEnabled,
      required int createdAtEpochMs,
      Value<int> rowid,
    });
typedef $$ContactsTableTableUpdateCompanionBuilder =
    ContactsTableCompanion Function({
      Value<String> id,
      Value<String> displayName,
      Value<String> signingPublicKeyHex,
      Value<String> encryptionPublicKeyHex,
      Value<bool> isVerified,
      Value<bool> receiptsEnabled,
      Value<int> createdAtEpochMs,
      Value<int> rowid,
    });

final class $$ContactsTableTableReferences
    extends BaseReferences<_$MeshDatabase, $ContactsTableTable, ContactRow> {
  $$ContactsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ConversationsTableTable, List<ConversationRow>>
  _conversationsTableRefsTable(_$MeshDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.conversationsTable,
        aliasName: $_aliasNameGenerator(
          db.contactsTable.id,
          db.conversationsTable.contactId,
        ),
      );

  $$ConversationsTableTableProcessedTableManager get conversationsTableRefs {
    final manager = $$ConversationsTableTableTableManager(
      $_db,
      $_db.conversationsTable,
    ).filter((f) => f.contactId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _conversationsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ContactsTableTableFilterComposer
    extends Composer<_$MeshDatabase, $ContactsTableTable> {
  $$ContactsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get receiptsEnabled => $composableBuilder(
    column: $table.receiptsEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> conversationsTableRefs(
    Expression<bool> Function($$ConversationsTableTableFilterComposer f) f,
  ) {
    final $$ConversationsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversationsTable,
      getReferencedColumn: (t) => t.contactId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableTableFilterComposer(
            $db: $db,
            $table: $db.conversationsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ContactsTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $ContactsTableTable> {
  $$ContactsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get receiptsEnabled => $composableBuilder(
    column: $table.receiptsEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContactsTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $ContactsTableTable> {
  $$ContactsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signingPublicKeyHex => $composableBuilder(
    column: $table.signingPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get encryptionPublicKeyHex => $composableBuilder(
    column: $table.encryptionPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isVerified => $composableBuilder(
    column: $table.isVerified,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get receiptsEnabled => $composableBuilder(
    column: $table.receiptsEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => column,
  );

  Expression<T> conversationsTableRefs<T extends Object>(
    Expression<T> Function($$ConversationsTableTableAnnotationComposer a) f,
  ) {
    final $$ConversationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.conversationsTable,
          getReferencedColumn: (t) => t.contactId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConversationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.conversationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ContactsTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $ContactsTableTable,
          ContactRow,
          $$ContactsTableTableFilterComposer,
          $$ContactsTableTableOrderingComposer,
          $$ContactsTableTableAnnotationComposer,
          $$ContactsTableTableCreateCompanionBuilder,
          $$ContactsTableTableUpdateCompanionBuilder,
          (ContactRow, $$ContactsTableTableReferences),
          ContactRow,
          PrefetchHooks Function({bool conversationsTableRefs})
        > {
  $$ContactsTableTableTableManager(_$MeshDatabase db, $ContactsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContactsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContactsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContactsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> signingPublicKeyHex = const Value.absent(),
                Value<String> encryptionPublicKeyHex = const Value.absent(),
                Value<bool> isVerified = const Value.absent(),
                Value<bool> receiptsEnabled = const Value.absent(),
                Value<int> createdAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContactsTableCompanion(
                id: id,
                displayName: displayName,
                signingPublicKeyHex: signingPublicKeyHex,
                encryptionPublicKeyHex: encryptionPublicKeyHex,
                isVerified: isVerified,
                receiptsEnabled: receiptsEnabled,
                createdAtEpochMs: createdAtEpochMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String signingPublicKeyHex,
                required String encryptionPublicKeyHex,
                Value<bool> isVerified = const Value.absent(),
                Value<bool> receiptsEnabled = const Value.absent(),
                required int createdAtEpochMs,
                Value<int> rowid = const Value.absent(),
              }) => ContactsTableCompanion.insert(
                id: id,
                displayName: displayName,
                signingPublicKeyHex: signingPublicKeyHex,
                encryptionPublicKeyHex: encryptionPublicKeyHex,
                isVerified: isVerified,
                receiptsEnabled: receiptsEnabled,
                createdAtEpochMs: createdAtEpochMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ContactsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conversationsTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (conversationsTableRefs) db.conversationsTable,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (conversationsTableRefs)
                    await $_getPrefetchedData<
                      ContactRow,
                      $ContactsTableTable,
                      ConversationRow
                    >(
                      currentTable: table,
                      referencedTable: $$ContactsTableTableReferences
                          ._conversationsTableRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ContactsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).conversationsTableRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.contactId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ContactsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $ContactsTableTable,
      ContactRow,
      $$ContactsTableTableFilterComposer,
      $$ContactsTableTableOrderingComposer,
      $$ContactsTableTableAnnotationComposer,
      $$ContactsTableTableCreateCompanionBuilder,
      $$ContactsTableTableUpdateCompanionBuilder,
      (ContactRow, $$ContactsTableTableReferences),
      ContactRow,
      PrefetchHooks Function({bool conversationsTableRefs})
    >;
typedef $$ConversationsTableTableCreateCompanionBuilder =
    ConversationsTableCompanion Function({
      required String id,
      required String contactId,
      Value<String?> lastMessagePreview,
      Value<int?> lastMessageAtEpochMs,
      Value<int> unreadCount,
      Value<int> rowid,
    });
typedef $$ConversationsTableTableUpdateCompanionBuilder =
    ConversationsTableCompanion Function({
      Value<String> id,
      Value<String> contactId,
      Value<String?> lastMessagePreview,
      Value<int?> lastMessageAtEpochMs,
      Value<int> unreadCount,
      Value<int> rowid,
    });

final class $$ConversationsTableTableReferences
    extends
        BaseReferences<
          _$MeshDatabase,
          $ConversationsTableTable,
          ConversationRow
        > {
  $$ConversationsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ContactsTableTable _contactIdTable(_$MeshDatabase db) =>
      db.contactsTable.createAlias(
        $_aliasNameGenerator(
          db.conversationsTable.contactId,
          db.contactsTable.id,
        ),
      );

  $$ContactsTableTableProcessedTableManager get contactId {
    final $_column = $_itemColumn<String>('contact_id')!;

    final manager = $$ContactsTableTableTableManager(
      $_db,
      $_db.contactsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_contactIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MessagesTableTable, List<MessageRow>>
  _messagesTableRefsTable(_$MeshDatabase db) => MultiTypedResultKey.fromTable(
    db.messagesTable,
    aliasName: $_aliasNameGenerator(
      db.conversationsTable.id,
      db.messagesTable.conversationId,
    ),
  );

  $$MessagesTableTableProcessedTableManager get messagesTableRefs {
    final manager = $$MessagesTableTableTableManager(
      $_db,
      $_db.messagesTable,
    ).filter((f) => f.conversationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_messagesTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConversationsTableTableFilterComposer
    extends Composer<_$MeshDatabase, $ConversationsTableTable> {
  $$ConversationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastMessageAtEpochMs => $composableBuilder(
    column: $table.lastMessageAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnFilters(column),
  );

  $$ContactsTableTableFilterComposer get contactId {
    final $$ContactsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.contactsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ContactsTableTableFilterComposer(
            $db: $db,
            $table: $db.contactsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> messagesTableRefs(
    Expression<bool> Function($$MessagesTableTableFilterComposer f) f,
  ) {
    final $$MessagesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messagesTable,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableTableFilterComposer(
            $db: $db,
            $table: $db.messagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $ConversationsTableTable> {
  $$ConversationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastMessageAtEpochMs => $composableBuilder(
    column: $table.lastMessageAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnOrderings(column),
  );

  $$ContactsTableTableOrderingComposer get contactId {
    final $$ContactsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.contactsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ContactsTableTableOrderingComposer(
            $db: $db,
            $table: $db.contactsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationsTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $ConversationsTableTable> {
  $$ConversationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastMessageAtEpochMs => $composableBuilder(
    column: $table.lastMessageAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => column,
  );

  $$ContactsTableTableAnnotationComposer get contactId {
    final $$ContactsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.contactId,
      referencedTable: $db.contactsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ContactsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.contactsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> messagesTableRefs<T extends Object>(
    Expression<T> Function($$MessagesTableTableAnnotationComposer a) f,
  ) {
    final $$MessagesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messagesTable,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.messagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $ConversationsTableTable,
          ConversationRow,
          $$ConversationsTableTableFilterComposer,
          $$ConversationsTableTableOrderingComposer,
          $$ConversationsTableTableAnnotationComposer,
          $$ConversationsTableTableCreateCompanionBuilder,
          $$ConversationsTableTableUpdateCompanionBuilder,
          (ConversationRow, $$ConversationsTableTableReferences),
          ConversationRow,
          PrefetchHooks Function({bool contactId, bool messagesTableRefs})
        > {
  $$ConversationsTableTableTableManager(
    _$MeshDatabase db,
    $ConversationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> contactId = const Value.absent(),
                Value<String?> lastMessagePreview = const Value.absent(),
                Value<int?> lastMessageAtEpochMs = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsTableCompanion(
                id: id,
                contactId: contactId,
                lastMessagePreview: lastMessagePreview,
                lastMessageAtEpochMs: lastMessageAtEpochMs,
                unreadCount: unreadCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String contactId,
                Value<String?> lastMessagePreview = const Value.absent(),
                Value<int?> lastMessageAtEpochMs = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsTableCompanion.insert(
                id: id,
                contactId: contactId,
                lastMessagePreview: lastMessagePreview,
                lastMessageAtEpochMs: lastMessageAtEpochMs,
                unreadCount: unreadCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ConversationsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({contactId = false, messagesTableRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (messagesTableRefs) db.messagesTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (contactId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.contactId,
                                    referencedTable:
                                        $$ConversationsTableTableReferences
                                            ._contactIdTable(db),
                                    referencedColumn:
                                        $$ConversationsTableTableReferences
                                            ._contactIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (messagesTableRefs)
                        await $_getPrefetchedData<
                          ConversationRow,
                          $ConversationsTableTable,
                          MessageRow
                        >(
                          currentTable: table,
                          referencedTable: $$ConversationsTableTableReferences
                              ._messagesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ConversationsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).messagesTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.conversationId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ConversationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $ConversationsTableTable,
      ConversationRow,
      $$ConversationsTableTableFilterComposer,
      $$ConversationsTableTableOrderingComposer,
      $$ConversationsTableTableAnnotationComposer,
      $$ConversationsTableTableCreateCompanionBuilder,
      $$ConversationsTableTableUpdateCompanionBuilder,
      (ConversationRow, $$ConversationsTableTableReferences),
      ConversationRow,
      PrefetchHooks Function({bool contactId, bool messagesTableRefs})
    >;
typedef $$MessagesTableTableCreateCompanionBuilder =
    MessagesTableCompanion Function({
      required String id,
      required String conversationId,
      required String msgIdHex,
      required String senderPublicKeyHex,
      required bool isOutgoing,
      required String body,
      Value<String?> replyToMsgIdHex,
      required String status,
      required int createdAtEpochMs,
      required int expiresAtEpochMs,
      Value<int?> deliveredAtEpochMs,
      Value<int> rowid,
    });
typedef $$MessagesTableTableUpdateCompanionBuilder =
    MessagesTableCompanion Function({
      Value<String> id,
      Value<String> conversationId,
      Value<String> msgIdHex,
      Value<String> senderPublicKeyHex,
      Value<bool> isOutgoing,
      Value<String> body,
      Value<String?> replyToMsgIdHex,
      Value<String> status,
      Value<int> createdAtEpochMs,
      Value<int> expiresAtEpochMs,
      Value<int?> deliveredAtEpochMs,
      Value<int> rowid,
    });

final class $$MessagesTableTableReferences
    extends BaseReferences<_$MeshDatabase, $MessagesTableTable, MessageRow> {
  $$MessagesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ConversationsTableTable _conversationIdTable(_$MeshDatabase db) =>
      db.conversationsTable.createAlias(
        $_aliasNameGenerator(
          db.messagesTable.conversationId,
          db.conversationsTable.id,
        ),
      );

  $$ConversationsTableTableProcessedTableManager get conversationId {
    final $_column = $_itemColumn<String>('conversation_id')!;

    final manager = $$ConversationsTableTableTableManager(
      $_db,
      $_db.conversationsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conversationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MessagesTableTableFilterComposer
    extends Composer<_$MeshDatabase, $MessagesTableTable> {
  $$MessagesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderPublicKeyHex => $composableBuilder(
    column: $table.senderPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replyToMsgIdHex => $composableBuilder(
    column: $table.replyToMsgIdHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deliveredAtEpochMs => $composableBuilder(
    column: $table.deliveredAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  $$ConversationsTableTableFilterComposer get conversationId {
    final $$ConversationsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversationsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableTableFilterComposer(
            $db: $db,
            $table: $db.conversationsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $MessagesTableTable> {
  $$MessagesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderPublicKeyHex => $composableBuilder(
    column: $table.senderPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replyToMsgIdHex => $composableBuilder(
    column: $table.replyToMsgIdHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deliveredAtEpochMs => $composableBuilder(
    column: $table.deliveredAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConversationsTableTableOrderingComposer get conversationId {
    final $$ConversationsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversationsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableTableOrderingComposer(
            $db: $db,
            $table: $db.conversationsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $MessagesTableTable> {
  $$MessagesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get msgIdHex =>
      $composableBuilder(column: $table.msgIdHex, builder: (column) => column);

  GeneratedColumn<String> get senderPublicKeyHex => $composableBuilder(
    column: $table.senderPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => column,
  );

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get replyToMsgIdHex => $composableBuilder(
    column: $table.replyToMsgIdHex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deliveredAtEpochMs => $composableBuilder(
    column: $table.deliveredAtEpochMs,
    builder: (column) => column,
  );

  $$ConversationsTableTableAnnotationComposer get conversationId {
    final $$ConversationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.conversationId,
          referencedTable: $db.conversationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConversationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.conversationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$MessagesTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $MessagesTableTable,
          MessageRow,
          $$MessagesTableTableFilterComposer,
          $$MessagesTableTableOrderingComposer,
          $$MessagesTableTableAnnotationComposer,
          $$MessagesTableTableCreateCompanionBuilder,
          $$MessagesTableTableUpdateCompanionBuilder,
          (MessageRow, $$MessagesTableTableReferences),
          MessageRow,
          PrefetchHooks Function({bool conversationId})
        > {
  $$MessagesTableTableTableManager(_$MeshDatabase db, $MessagesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> msgIdHex = const Value.absent(),
                Value<String> senderPublicKeyHex = const Value.absent(),
                Value<bool> isOutgoing = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> replyToMsgIdHex = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAtEpochMs = const Value.absent(),
                Value<int> expiresAtEpochMs = const Value.absent(),
                Value<int?> deliveredAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesTableCompanion(
                id: id,
                conversationId: conversationId,
                msgIdHex: msgIdHex,
                senderPublicKeyHex: senderPublicKeyHex,
                isOutgoing: isOutgoing,
                body: body,
                replyToMsgIdHex: replyToMsgIdHex,
                status: status,
                createdAtEpochMs: createdAtEpochMs,
                expiresAtEpochMs: expiresAtEpochMs,
                deliveredAtEpochMs: deliveredAtEpochMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String conversationId,
                required String msgIdHex,
                required String senderPublicKeyHex,
                required bool isOutgoing,
                required String body,
                Value<String?> replyToMsgIdHex = const Value.absent(),
                required String status,
                required int createdAtEpochMs,
                required int expiresAtEpochMs,
                Value<int?> deliveredAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesTableCompanion.insert(
                id: id,
                conversationId: conversationId,
                msgIdHex: msgIdHex,
                senderPublicKeyHex: senderPublicKeyHex,
                isOutgoing: isOutgoing,
                body: body,
                replyToMsgIdHex: replyToMsgIdHex,
                status: status,
                createdAtEpochMs: createdAtEpochMs,
                expiresAtEpochMs: expiresAtEpochMs,
                deliveredAtEpochMs: deliveredAtEpochMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MessagesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conversationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (conversationId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.conversationId,
                                referencedTable: $$MessagesTableTableReferences
                                    ._conversationIdTable(db),
                                referencedColumn: $$MessagesTableTableReferences
                                    ._conversationIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MessagesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $MessagesTableTable,
      MessageRow,
      $$MessagesTableTableFilterComposer,
      $$MessagesTableTableOrderingComposer,
      $$MessagesTableTableAnnotationComposer,
      $$MessagesTableTableCreateCompanionBuilder,
      $$MessagesTableTableUpdateCompanionBuilder,
      (MessageRow, $$MessagesTableTableReferences),
      MessageRow,
      PrefetchHooks Function({bool conversationId})
    >;
typedef $$RelayEnvelopesTableTableCreateCompanionBuilder =
    RelayEnvelopesTableCompanion Function({
      required String msgIdHex,
      required Uint8List rawBytes,
      required int sizeBytes,
      required int expiresAtEpochMs,
      required int hopsLeft,
      required int copiesLeft,
      required int priority,
      required int firstSeenAtEpochMs,
      Value<bool> isOwnMessage,
      Value<int> rowid,
    });
typedef $$RelayEnvelopesTableTableUpdateCompanionBuilder =
    RelayEnvelopesTableCompanion Function({
      Value<String> msgIdHex,
      Value<Uint8List> rawBytes,
      Value<int> sizeBytes,
      Value<int> expiresAtEpochMs,
      Value<int> hopsLeft,
      Value<int> copiesLeft,
      Value<int> priority,
      Value<int> firstSeenAtEpochMs,
      Value<bool> isOwnMessage,
      Value<int> rowid,
    });

class $$RelayEnvelopesTableTableFilterComposer
    extends Composer<_$MeshDatabase, $RelayEnvelopesTableTable> {
  $$RelayEnvelopesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get rawBytes => $composableBuilder(
    column: $table.rawBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hopsLeft => $composableBuilder(
    column: $table.hopsLeft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get copiesLeft => $composableBuilder(
    column: $table.copiesLeft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstSeenAtEpochMs => $composableBuilder(
    column: $table.firstSeenAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOwnMessage => $composableBuilder(
    column: $table.isOwnMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RelayEnvelopesTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $RelayEnvelopesTableTable> {
  $$RelayEnvelopesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get rawBytes => $composableBuilder(
    column: $table.rawBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hopsLeft => $composableBuilder(
    column: $table.hopsLeft,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get copiesLeft => $composableBuilder(
    column: $table.copiesLeft,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstSeenAtEpochMs => $composableBuilder(
    column: $table.firstSeenAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOwnMessage => $composableBuilder(
    column: $table.isOwnMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RelayEnvelopesTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $RelayEnvelopesTableTable> {
  $$RelayEnvelopesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get msgIdHex =>
      $composableBuilder(column: $table.msgIdHex, builder: (column) => column);

  GeneratedColumn<Uint8List> get rawBytes =>
      $composableBuilder(column: $table.rawBytes, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hopsLeft =>
      $composableBuilder(column: $table.hopsLeft, builder: (column) => column);

  GeneratedColumn<int> get copiesLeft => $composableBuilder(
    column: $table.copiesLeft,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<int> get firstSeenAtEpochMs => $composableBuilder(
    column: $table.firstSeenAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isOwnMessage => $composableBuilder(
    column: $table.isOwnMessage,
    builder: (column) => column,
  );
}

class $$RelayEnvelopesTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $RelayEnvelopesTableTable,
          RelayEnvelopeRow,
          $$RelayEnvelopesTableTableFilterComposer,
          $$RelayEnvelopesTableTableOrderingComposer,
          $$RelayEnvelopesTableTableAnnotationComposer,
          $$RelayEnvelopesTableTableCreateCompanionBuilder,
          $$RelayEnvelopesTableTableUpdateCompanionBuilder,
          (
            RelayEnvelopeRow,
            BaseReferences<
              _$MeshDatabase,
              $RelayEnvelopesTableTable,
              RelayEnvelopeRow
            >,
          ),
          RelayEnvelopeRow,
          PrefetchHooks Function()
        > {
  $$RelayEnvelopesTableTableTableManager(
    _$MeshDatabase db,
    $RelayEnvelopesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RelayEnvelopesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RelayEnvelopesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RelayEnvelopesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> msgIdHex = const Value.absent(),
                Value<Uint8List> rawBytes = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> expiresAtEpochMs = const Value.absent(),
                Value<int> hopsLeft = const Value.absent(),
                Value<int> copiesLeft = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<int> firstSeenAtEpochMs = const Value.absent(),
                Value<bool> isOwnMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RelayEnvelopesTableCompanion(
                msgIdHex: msgIdHex,
                rawBytes: rawBytes,
                sizeBytes: sizeBytes,
                expiresAtEpochMs: expiresAtEpochMs,
                hopsLeft: hopsLeft,
                copiesLeft: copiesLeft,
                priority: priority,
                firstSeenAtEpochMs: firstSeenAtEpochMs,
                isOwnMessage: isOwnMessage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String msgIdHex,
                required Uint8List rawBytes,
                required int sizeBytes,
                required int expiresAtEpochMs,
                required int hopsLeft,
                required int copiesLeft,
                required int priority,
                required int firstSeenAtEpochMs,
                Value<bool> isOwnMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RelayEnvelopesTableCompanion.insert(
                msgIdHex: msgIdHex,
                rawBytes: rawBytes,
                sizeBytes: sizeBytes,
                expiresAtEpochMs: expiresAtEpochMs,
                hopsLeft: hopsLeft,
                copiesLeft: copiesLeft,
                priority: priority,
                firstSeenAtEpochMs: firstSeenAtEpochMs,
                isOwnMessage: isOwnMessage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RelayEnvelopesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $RelayEnvelopesTableTable,
      RelayEnvelopeRow,
      $$RelayEnvelopesTableTableFilterComposer,
      $$RelayEnvelopesTableTableOrderingComposer,
      $$RelayEnvelopesTableTableAnnotationComposer,
      $$RelayEnvelopesTableTableCreateCompanionBuilder,
      $$RelayEnvelopesTableTableUpdateCompanionBuilder,
      (
        RelayEnvelopeRow,
        BaseReferences<
          _$MeshDatabase,
          $RelayEnvelopesTableTable,
          RelayEnvelopeRow
        >,
      ),
      RelayEnvelopeRow,
      PrefetchHooks Function()
    >;
typedef $$SeenIdsTableTableCreateCompanionBuilder =
    SeenIdsTableCompanion Function({
      required String msgIdHex,
      required int expiresAtEpochMs,
      Value<int> rowid,
    });
typedef $$SeenIdsTableTableUpdateCompanionBuilder =
    SeenIdsTableCompanion Function({
      Value<String> msgIdHex,
      Value<int> expiresAtEpochMs,
      Value<int> rowid,
    });

class $$SeenIdsTableTableFilterComposer
    extends Composer<_$MeshDatabase, $SeenIdsTableTable> {
  $$SeenIdsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SeenIdsTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $SeenIdsTableTable> {
  $$SeenIdsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SeenIdsTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $SeenIdsTableTable> {
  $$SeenIdsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get msgIdHex =>
      $composableBuilder(column: $table.msgIdHex, builder: (column) => column);

  GeneratedColumn<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => column,
  );
}

class $$SeenIdsTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $SeenIdsTableTable,
          SeenIdRow,
          $$SeenIdsTableTableFilterComposer,
          $$SeenIdsTableTableOrderingComposer,
          $$SeenIdsTableTableAnnotationComposer,
          $$SeenIdsTableTableCreateCompanionBuilder,
          $$SeenIdsTableTableUpdateCompanionBuilder,
          (
            SeenIdRow,
            BaseReferences<_$MeshDatabase, $SeenIdsTableTable, SeenIdRow>,
          ),
          SeenIdRow,
          PrefetchHooks Function()
        > {
  $$SeenIdsTableTableTableManager(_$MeshDatabase db, $SeenIdsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeenIdsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeenIdsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeenIdsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> msgIdHex = const Value.absent(),
                Value<int> expiresAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeenIdsTableCompanion(
                msgIdHex: msgIdHex,
                expiresAtEpochMs: expiresAtEpochMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String msgIdHex,
                required int expiresAtEpochMs,
                Value<int> rowid = const Value.absent(),
              }) => SeenIdsTableCompanion.insert(
                msgIdHex: msgIdHex,
                expiresAtEpochMs: expiresAtEpochMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SeenIdsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $SeenIdsTableTable,
      SeenIdRow,
      $$SeenIdsTableTableFilterComposer,
      $$SeenIdsTableTableOrderingComposer,
      $$SeenIdsTableTableAnnotationComposer,
      $$SeenIdsTableTableCreateCompanionBuilder,
      $$SeenIdsTableTableUpdateCompanionBuilder,
      (
        SeenIdRow,
        BaseReferences<_$MeshDatabase, $SeenIdsTableTable, SeenIdRow>,
      ),
      SeenIdRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableTableCreateCompanionBuilder =
    OutboxTableCompanion Function({
      required String msgIdHex,
      required String conversationId,
      required String recipientPublicKeyHex,
      required String status,
      required int createdAtEpochMs,
      required int expiresAtEpochMs,
      Value<int?> lastAttemptAtEpochMs,
      Value<int> rowid,
    });
typedef $$OutboxTableTableUpdateCompanionBuilder =
    OutboxTableCompanion Function({
      Value<String> msgIdHex,
      Value<String> conversationId,
      Value<String> recipientPublicKeyHex,
      Value<String> status,
      Value<int> createdAtEpochMs,
      Value<int> expiresAtEpochMs,
      Value<int?> lastAttemptAtEpochMs,
      Value<int> rowid,
    });

class $$OutboxTableTableFilterComposer
    extends Composer<_$MeshDatabase, $OutboxTableTable> {
  $$OutboxTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipientPublicKeyHex => $composableBuilder(
    column: $table.recipientPublicKeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastAttemptAtEpochMs => $composableBuilder(
    column: $table.lastAttemptAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $OutboxTableTable> {
  $$OutboxTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get msgIdHex => $composableBuilder(
    column: $table.msgIdHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipientPublicKeyHex => $composableBuilder(
    column: $table.recipientPublicKeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastAttemptAtEpochMs => $composableBuilder(
    column: $table.lastAttemptAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $OutboxTableTable> {
  $$OutboxTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get msgIdHex =>
      $composableBuilder(column: $table.msgIdHex, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recipientPublicKeyHex => $composableBuilder(
    column: $table.recipientPublicKeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAtEpochMs => $composableBuilder(
    column: $table.createdAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAtEpochMs => $composableBuilder(
    column: $table.expiresAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastAttemptAtEpochMs => $composableBuilder(
    column: $table.lastAttemptAtEpochMs,
    builder: (column) => column,
  );
}

class $$OutboxTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $OutboxTableTable,
          OutboxRow,
          $$OutboxTableTableFilterComposer,
          $$OutboxTableTableOrderingComposer,
          $$OutboxTableTableAnnotationComposer,
          $$OutboxTableTableCreateCompanionBuilder,
          $$OutboxTableTableUpdateCompanionBuilder,
          (
            OutboxRow,
            BaseReferences<_$MeshDatabase, $OutboxTableTable, OutboxRow>,
          ),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableTableManager(_$MeshDatabase db, $OutboxTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> msgIdHex = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> recipientPublicKeyHex = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAtEpochMs = const Value.absent(),
                Value<int> expiresAtEpochMs = const Value.absent(),
                Value<int?> lastAttemptAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxTableCompanion(
                msgIdHex: msgIdHex,
                conversationId: conversationId,
                recipientPublicKeyHex: recipientPublicKeyHex,
                status: status,
                createdAtEpochMs: createdAtEpochMs,
                expiresAtEpochMs: expiresAtEpochMs,
                lastAttemptAtEpochMs: lastAttemptAtEpochMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String msgIdHex,
                required String conversationId,
                required String recipientPublicKeyHex,
                required String status,
                required int createdAtEpochMs,
                required int expiresAtEpochMs,
                Value<int?> lastAttemptAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxTableCompanion.insert(
                msgIdHex: msgIdHex,
                conversationId: conversationId,
                recipientPublicKeyHex: recipientPublicKeyHex,
                status: status,
                createdAtEpochMs: createdAtEpochMs,
                expiresAtEpochMs: expiresAtEpochMs,
                lastAttemptAtEpochMs: lastAttemptAtEpochMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $OutboxTableTable,
      OutboxRow,
      $$OutboxTableTableFilterComposer,
      $$OutboxTableTableOrderingComposer,
      $$OutboxTableTableAnnotationComposer,
      $$OutboxTableTableCreateCompanionBuilder,
      $$OutboxTableTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$MeshDatabase, $OutboxTableTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$PeerStatsTableTableCreateCompanionBuilder =
    PeerStatsTableCompanion Function({
      required String ephemeralNodeId,
      required int lastSeenAtEpochMs,
      Value<int> bytesSent,
      Value<int> bytesReceived,
      Value<int> envelopesRelayed,
      Value<int> misbehaviorScore,
      Value<int> rowid,
    });
typedef $$PeerStatsTableTableUpdateCompanionBuilder =
    PeerStatsTableCompanion Function({
      Value<String> ephemeralNodeId,
      Value<int> lastSeenAtEpochMs,
      Value<int> bytesSent,
      Value<int> bytesReceived,
      Value<int> envelopesRelayed,
      Value<int> misbehaviorScore,
      Value<int> rowid,
    });

class $$PeerStatsTableTableFilterComposer
    extends Composer<_$MeshDatabase, $PeerStatsTableTable> {
  $$PeerStatsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ephemeralNodeId => $composableBuilder(
    column: $table.ephemeralNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenAtEpochMs => $composableBuilder(
    column: $table.lastSeenAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesSent => $composableBuilder(
    column: $table.bytesSent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesReceived => $composableBuilder(
    column: $table.bytesReceived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get envelopesRelayed => $composableBuilder(
    column: $table.envelopesRelayed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get misbehaviorScore => $composableBuilder(
    column: $table.misbehaviorScore,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeerStatsTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $PeerStatsTableTable> {
  $$PeerStatsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ephemeralNodeId => $composableBuilder(
    column: $table.ephemeralNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenAtEpochMs => $composableBuilder(
    column: $table.lastSeenAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesSent => $composableBuilder(
    column: $table.bytesSent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesReceived => $composableBuilder(
    column: $table.bytesReceived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get envelopesRelayed => $composableBuilder(
    column: $table.envelopesRelayed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get misbehaviorScore => $composableBuilder(
    column: $table.misbehaviorScore,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeerStatsTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $PeerStatsTableTable> {
  $$PeerStatsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ephemeralNodeId => $composableBuilder(
    column: $table.ephemeralNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSeenAtEpochMs => $composableBuilder(
    column: $table.lastSeenAtEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bytesSent =>
      $composableBuilder(column: $table.bytesSent, builder: (column) => column);

  GeneratedColumn<int> get bytesReceived => $composableBuilder(
    column: $table.bytesReceived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get envelopesRelayed => $composableBuilder(
    column: $table.envelopesRelayed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get misbehaviorScore => $composableBuilder(
    column: $table.misbehaviorScore,
    builder: (column) => column,
  );
}

class $$PeerStatsTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $PeerStatsTableTable,
          PeerStatRow,
          $$PeerStatsTableTableFilterComposer,
          $$PeerStatsTableTableOrderingComposer,
          $$PeerStatsTableTableAnnotationComposer,
          $$PeerStatsTableTableCreateCompanionBuilder,
          $$PeerStatsTableTableUpdateCompanionBuilder,
          (
            PeerStatRow,
            BaseReferences<_$MeshDatabase, $PeerStatsTableTable, PeerStatRow>,
          ),
          PeerStatRow,
          PrefetchHooks Function()
        > {
  $$PeerStatsTableTableTableManager(
    _$MeshDatabase db,
    $PeerStatsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeerStatsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeerStatsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeerStatsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ephemeralNodeId = const Value.absent(),
                Value<int> lastSeenAtEpochMs = const Value.absent(),
                Value<int> bytesSent = const Value.absent(),
                Value<int> bytesReceived = const Value.absent(),
                Value<int> envelopesRelayed = const Value.absent(),
                Value<int> misbehaviorScore = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeerStatsTableCompanion(
                ephemeralNodeId: ephemeralNodeId,
                lastSeenAtEpochMs: lastSeenAtEpochMs,
                bytesSent: bytesSent,
                bytesReceived: bytesReceived,
                envelopesRelayed: envelopesRelayed,
                misbehaviorScore: misbehaviorScore,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ephemeralNodeId,
                required int lastSeenAtEpochMs,
                Value<int> bytesSent = const Value.absent(),
                Value<int> bytesReceived = const Value.absent(),
                Value<int> envelopesRelayed = const Value.absent(),
                Value<int> misbehaviorScore = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeerStatsTableCompanion.insert(
                ephemeralNodeId: ephemeralNodeId,
                lastSeenAtEpochMs: lastSeenAtEpochMs,
                bytesSent: bytesSent,
                bytesReceived: bytesReceived,
                envelopesRelayed: envelopesRelayed,
                misbehaviorScore: misbehaviorScore,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeerStatsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $PeerStatsTableTable,
      PeerStatRow,
      $$PeerStatsTableTableFilterComposer,
      $$PeerStatsTableTableOrderingComposer,
      $$PeerStatsTableTableAnnotationComposer,
      $$PeerStatsTableTableCreateCompanionBuilder,
      $$PeerStatsTableTableUpdateCompanionBuilder,
      (
        PeerStatRow,
        BaseReferences<_$MeshDatabase, $PeerStatsTableTable, PeerStatRow>,
      ),
      PeerStatRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableTableCreateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<int> id,
      required String displayName,
      required int defaultExpiryHours,
      required int defaultHopLimit,
      required int relayStorageCapBytes,
      required int relayMaxEnvelopes,
      required String powerMode,
      required bool receiptsEnabledByDefault,
      required bool appLockEnabled,
      required String localeCode,
      Value<String> themeMode,
      Value<bool> autoStartOnBoot,
      Value<String> featureFlagsJson,
    });
typedef $$SettingsTableTableUpdateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<int> defaultExpiryHours,
      Value<int> defaultHopLimit,
      Value<int> relayStorageCapBytes,
      Value<int> relayMaxEnvelopes,
      Value<String> powerMode,
      Value<bool> receiptsEnabledByDefault,
      Value<bool> appLockEnabled,
      Value<String> localeCode,
      Value<String> themeMode,
      Value<bool> autoStartOnBoot,
      Value<String> featureFlagsJson,
    });

class $$SettingsTableTableFilterComposer
    extends Composer<_$MeshDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultExpiryHours => $composableBuilder(
    column: $table.defaultExpiryHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultHopLimit => $composableBuilder(
    column: $table.defaultHopLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get relayStorageCapBytes => $composableBuilder(
    column: $table.relayStorageCapBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get relayMaxEnvelopes => $composableBuilder(
    column: $table.relayMaxEnvelopes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get powerMode => $composableBuilder(
    column: $table.powerMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get receiptsEnabledByDefault => $composableBuilder(
    column: $table.receiptsEnabledByDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoStartOnBoot => $composableBuilder(
    column: $table.autoStartOnBoot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get featureFlagsJson => $composableBuilder(
    column: $table.featureFlagsJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableTableOrderingComposer
    extends Composer<_$MeshDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultExpiryHours => $composableBuilder(
    column: $table.defaultExpiryHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultHopLimit => $composableBuilder(
    column: $table.defaultHopLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get relayStorageCapBytes => $composableBuilder(
    column: $table.relayStorageCapBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get relayMaxEnvelopes => $composableBuilder(
    column: $table.relayMaxEnvelopes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get powerMode => $composableBuilder(
    column: $table.powerMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get receiptsEnabledByDefault => $composableBuilder(
    column: $table.receiptsEnabledByDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoStartOnBoot => $composableBuilder(
    column: $table.autoStartOnBoot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get featureFlagsJson => $composableBuilder(
    column: $table.featureFlagsJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableTableAnnotationComposer
    extends Composer<_$MeshDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultExpiryHours => $composableBuilder(
    column: $table.defaultExpiryHours,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultHopLimit => $composableBuilder(
    column: $table.defaultHopLimit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get relayStorageCapBytes => $composableBuilder(
    column: $table.relayStorageCapBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get relayMaxEnvelopes => $composableBuilder(
    column: $table.relayMaxEnvelopes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get powerMode =>
      $composableBuilder(column: $table.powerMode, builder: (column) => column);

  GeneratedColumn<bool> get receiptsEnabledByDefault => $composableBuilder(
    column: $table.receiptsEnabledByDefault,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get appLockEnabled => $composableBuilder(
    column: $table.appLockEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<bool> get autoStartOnBoot => $composableBuilder(
    column: $table.autoStartOnBoot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get featureFlagsJson => $composableBuilder(
    column: $table.featureFlagsJson,
    builder: (column) => column,
  );
}

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$MeshDatabase,
          $SettingsTableTable,
          SettingsRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<_$MeshDatabase, $SettingsTableTable, SettingsRow>,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(_$MeshDatabase db, $SettingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<int> defaultExpiryHours = const Value.absent(),
                Value<int> defaultHopLimit = const Value.absent(),
                Value<int> relayStorageCapBytes = const Value.absent(),
                Value<int> relayMaxEnvelopes = const Value.absent(),
                Value<String> powerMode = const Value.absent(),
                Value<bool> receiptsEnabledByDefault = const Value.absent(),
                Value<bool> appLockEnabled = const Value.absent(),
                Value<String> localeCode = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<bool> autoStartOnBoot = const Value.absent(),
                Value<String> featureFlagsJson = const Value.absent(),
              }) => SettingsTableCompanion(
                id: id,
                displayName: displayName,
                defaultExpiryHours: defaultExpiryHours,
                defaultHopLimit: defaultHopLimit,
                relayStorageCapBytes: relayStorageCapBytes,
                relayMaxEnvelopes: relayMaxEnvelopes,
                powerMode: powerMode,
                receiptsEnabledByDefault: receiptsEnabledByDefault,
                appLockEnabled: appLockEnabled,
                localeCode: localeCode,
                themeMode: themeMode,
                autoStartOnBoot: autoStartOnBoot,
                featureFlagsJson: featureFlagsJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String displayName,
                required int defaultExpiryHours,
                required int defaultHopLimit,
                required int relayStorageCapBytes,
                required int relayMaxEnvelopes,
                required String powerMode,
                required bool receiptsEnabledByDefault,
                required bool appLockEnabled,
                required String localeCode,
                Value<String> themeMode = const Value.absent(),
                Value<bool> autoStartOnBoot = const Value.absent(),
                Value<String> featureFlagsJson = const Value.absent(),
              }) => SettingsTableCompanion.insert(
                id: id,
                displayName: displayName,
                defaultExpiryHours: defaultExpiryHours,
                defaultHopLimit: defaultHopLimit,
                relayStorageCapBytes: relayStorageCapBytes,
                relayMaxEnvelopes: relayMaxEnvelopes,
                powerMode: powerMode,
                receiptsEnabledByDefault: receiptsEnabledByDefault,
                appLockEnabled: appLockEnabled,
                localeCode: localeCode,
                themeMode: themeMode,
                autoStartOnBoot: autoStartOnBoot,
                featureFlagsJson: featureFlagsJson,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$MeshDatabase,
      $SettingsTableTable,
      SettingsRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (
        SettingsRow,
        BaseReferences<_$MeshDatabase, $SettingsTableTable, SettingsRow>,
      ),
      SettingsRow,
      PrefetchHooks Function()
    >;

class $MeshDatabaseManager {
  final _$MeshDatabase _db;
  $MeshDatabaseManager(this._db);
  $$IdentityTableTableTableManager get identityTable =>
      $$IdentityTableTableTableManager(_db, _db.identityTable);
  $$ContactsTableTableTableManager get contactsTable =>
      $$ContactsTableTableTableManager(_db, _db.contactsTable);
  $$ConversationsTableTableTableManager get conversationsTable =>
      $$ConversationsTableTableTableManager(_db, _db.conversationsTable);
  $$MessagesTableTableTableManager get messagesTable =>
      $$MessagesTableTableTableManager(_db, _db.messagesTable);
  $$RelayEnvelopesTableTableTableManager get relayEnvelopesTable =>
      $$RelayEnvelopesTableTableTableManager(_db, _db.relayEnvelopesTable);
  $$SeenIdsTableTableTableManager get seenIdsTable =>
      $$SeenIdsTableTableTableManager(_db, _db.seenIdsTable);
  $$OutboxTableTableTableManager get outboxTable =>
      $$OutboxTableTableTableManager(_db, _db.outboxTable);
  $$PeerStatsTableTableTableManager get peerStatsTable =>
      $$PeerStatsTableTableTableManager(_db, _db.peerStatsTable);
  $$SettingsTableTableTableManager get settingsTable =>
      $$SettingsTableTableTableManager(_db, _db.settingsTable);
}
