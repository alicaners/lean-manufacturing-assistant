// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $OutboxOperationsTable extends OutboxOperations
    with TableInfo<$OutboxOperationsTable, OutboxOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OutboxStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(OutboxStatus.pending.name),
      ).withConverter<OutboxStatus>($OutboxOperationsTable.$converterstatus);
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sequence,
    operationId,
    userId,
    method,
    path,
    body,
    entityId,
    status,
    attempts,
    nextAttemptAt,
    lastError,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxOperation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sequence};
  @override
  OutboxOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxOperation(
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      ),
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      ),
      status: $OutboxOperationsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OutboxOperationsTable createAlias(String alias) {
    return $OutboxOperationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<OutboxStatus, String, String> $converterstatus =
      const EnumNameConverter<OutboxStatus>(OutboxStatus.values);
}

class OutboxOperation extends DataClass implements Insertable<OutboxOperation> {
  /// Position in the queue: operations are sent strictly in this order.
  final int sequence;

  /// Given when the operation is made and sent as the Idempotency-Key,
  /// so sending it again never applies it twice.
  final String operationId;

  /// The queue belongs to the user who made the operations.
  final String userId;
  final String method;
  final String path;

  /// The request body as JSON, if there is one.
  final String? body;

  /// The local record the operation is about, so its status can be updated after sending.
  final String? entityId;
  final OutboxStatus status;

  /// How many times sending has failed.
  final int attempts;

  /// Not sent before this time; moved later after every failure.
  final DateTime? nextAttemptAt;
  final String? lastError;
  final DateTime createdAt;
  const OutboxOperation({
    required this.sequence,
    required this.operationId,
    required this.userId,
    required this.method,
    required this.path,
    this.body,
    this.entityId,
    required this.status,
    required this.attempts,
    this.nextAttemptAt,
    this.lastError,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sequence'] = Variable<int>(sequence);
    map['operation_id'] = Variable<String>(operationId);
    map['user_id'] = Variable<String>(userId);
    map['method'] = Variable<String>(method);
    map['path'] = Variable<String>(path);
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    if (!nullToAbsent || entityId != null) {
      map['entity_id'] = Variable<String>(entityId);
    }
    {
      map['status'] = Variable<String>(
        $OutboxOperationsTable.$converterstatus.toSql(status),
      );
    }
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OutboxOperationsCompanion toCompanion(bool nullToAbsent) {
    return OutboxOperationsCompanion(
      sequence: Value(sequence),
      operationId: Value(operationId),
      userId: Value(userId),
      method: Value(method),
      path: Value(path),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      entityId: entityId == null && nullToAbsent
          ? const Value.absent()
          : Value(entityId),
      status: Value(status),
      attempts: Value(attempts),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
    );
  }

  factory OutboxOperation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxOperation(
      sequence: serializer.fromJson<int>(json['sequence']),
      operationId: serializer.fromJson<String>(json['operationId']),
      userId: serializer.fromJson<String>(json['userId']),
      method: serializer.fromJson<String>(json['method']),
      path: serializer.fromJson<String>(json['path']),
      body: serializer.fromJson<String?>(json['body']),
      entityId: serializer.fromJson<String?>(json['entityId']),
      status: $OutboxOperationsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sequence': serializer.toJson<int>(sequence),
      'operationId': serializer.toJson<String>(operationId),
      'userId': serializer.toJson<String>(userId),
      'method': serializer.toJson<String>(method),
      'path': serializer.toJson<String>(path),
      'body': serializer.toJson<String?>(body),
      'entityId': serializer.toJson<String?>(entityId),
      'status': serializer.toJson<String>(
        $OutboxOperationsTable.$converterstatus.toJson(status),
      ),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OutboxOperation copyWith({
    int? sequence,
    String? operationId,
    String? userId,
    String? method,
    String? path,
    Value<String?> body = const Value.absent(),
    Value<String?> entityId = const Value.absent(),
    OutboxStatus? status,
    int? attempts,
    Value<DateTime?> nextAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
  }) => OutboxOperation(
    sequence: sequence ?? this.sequence,
    operationId: operationId ?? this.operationId,
    userId: userId ?? this.userId,
    method: method ?? this.method,
    path: path ?? this.path,
    body: body.present ? body.value : this.body,
    entityId: entityId.present ? entityId.value : this.entityId,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
  );
  OutboxOperation copyWithCompanion(OutboxOperationsCompanion data) {
    return OutboxOperation(
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      userId: data.userId.present ? data.userId.value : this.userId,
      method: data.method.present ? data.method.value : this.method,
      path: data.path.present ? data.path.value : this.path,
      body: data.body.present ? data.body.value : this.body,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperation(')
          ..write('sequence: $sequence, ')
          ..write('operationId: $operationId, ')
          ..write('userId: $userId, ')
          ..write('method: $method, ')
          ..write('path: $path, ')
          ..write('body: $body, ')
          ..write('entityId: $entityId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sequence,
    operationId,
    userId,
    method,
    path,
    body,
    entityId,
    status,
    attempts,
    nextAttemptAt,
    lastError,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxOperation &&
          other.sequence == this.sequence &&
          other.operationId == this.operationId &&
          other.userId == this.userId &&
          other.method == this.method &&
          other.path == this.path &&
          other.body == this.body &&
          other.entityId == this.entityId &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt);
}

class OutboxOperationsCompanion extends UpdateCompanion<OutboxOperation> {
  final Value<int> sequence;
  final Value<String> operationId;
  final Value<String> userId;
  final Value<String> method;
  final Value<String> path;
  final Value<String?> body;
  final Value<String?> entityId;
  final Value<OutboxStatus> status;
  final Value<int> attempts;
  final Value<DateTime?> nextAttemptAt;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  const OutboxOperationsCompanion({
    this.sequence = const Value.absent(),
    this.operationId = const Value.absent(),
    this.userId = const Value.absent(),
    this.method = const Value.absent(),
    this.path = const Value.absent(),
    this.body = const Value.absent(),
    this.entityId = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  OutboxOperationsCompanion.insert({
    this.sequence = const Value.absent(),
    required String operationId,
    required String userId,
    required String method,
    required String path,
    this.body = const Value.absent(),
    this.entityId = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    required DateTime createdAt,
  }) : operationId = Value(operationId),
       userId = Value(userId),
       method = Value(method),
       path = Value(path),
       createdAt = Value(createdAt);
  static Insertable<OutboxOperation> custom({
    Expression<int>? sequence,
    Expression<String>? operationId,
    Expression<String>? userId,
    Expression<String>? method,
    Expression<String>? path,
    Expression<String>? body,
    Expression<String>? entityId,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<DateTime>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (sequence != null) 'sequence': sequence,
      if (operationId != null) 'operation_id': operationId,
      if (userId != null) 'user_id': userId,
      if (method != null) 'method': method,
      if (path != null) 'path': path,
      if (body != null) 'body': body,
      if (entityId != null) 'entity_id': entityId,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  OutboxOperationsCompanion copyWith({
    Value<int>? sequence,
    Value<String>? operationId,
    Value<String>? userId,
    Value<String>? method,
    Value<String>? path,
    Value<String?>? body,
    Value<String?>? entityId,
    Value<OutboxStatus>? status,
    Value<int>? attempts,
    Value<DateTime?>? nextAttemptAt,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
  }) {
    return OutboxOperationsCompanion(
      sequence: sequence ?? this.sequence,
      operationId: operationId ?? this.operationId,
      userId: userId ?? this.userId,
      method: method ?? this.method,
      path: path ?? this.path,
      body: body ?? this.body,
      entityId: entityId ?? this.entityId,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $OutboxOperationsTable.$converterstatus.toSql(status.value),
      );
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperationsCompanion(')
          ..write('sequence: $sequence, ')
          ..write('operationId: $operationId, ')
          ..write('userId: $userId, ')
          ..write('method: $method, ')
          ..write('path: $path, ')
          ..write('body: $body, ')
          ..write('entityId: $entityId, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $LocalDowntimesTable extends LocalDowntimes
    with TableInfo<$LocalDowntimesTable, LocalDowntime> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalDowntimesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineIdMeta = const VerificationMeta(
    'machineId',
  );
  @override
  late final GeneratedColumn<String> machineId = GeneratedColumn<String>(
    'machine_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineNameMeta = const VerificationMeta(
    'machineName',
  );
  @override
  late final GeneratedColumn<String> machineName = GeneratedColumn<String>(
    'machine_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DowntimeReason, String> reason =
      GeneratedColumn<String>(
        'reason',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DowntimeReason>($LocalDowntimesTable.$converterreason);
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DowntimeStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(DowntimeStatus.open.name),
      ).withConverter<DowntimeStatus>($LocalDowntimesTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<DowntimeSyncState, String>
  syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(DowntimeSyncState.pending.name),
  ).withConverter<DowntimeSyncState>($LocalDowntimesTable.$convertersyncState);
  static const VerificationMeta _rejectionReasonMeta = const VerificationMeta(
    'rejectionReason',
  );
  @override
  late final GeneratedColumn<String> rejectionReason = GeneratedColumn<String>(
    'rejection_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    serverId,
    userId,
    machineId,
    machineName,
    reason,
    description,
    status,
    syncState,
    rejectionReason,
    openedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_downtimes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalDowntime> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('machine_id')) {
      context.handle(
        _machineIdMeta,
        machineId.isAcceptableOrUnknown(data['machine_id']!, _machineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_machineIdMeta);
    }
    if (data.containsKey('machine_name')) {
      context.handle(
        _machineNameMeta,
        machineName.isAcceptableOrUnknown(
          data['machine_name']!,
          _machineNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_machineNameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('rejection_reason')) {
      context.handle(
        _rejectionReasonMeta,
        rejectionReason.isAcceptableOrUnknown(
          data['rejection_reason']!,
          _rejectionReasonMeta,
        ),
      );
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  LocalDowntime map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalDowntime(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      machineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_id'],
      )!,
      machineName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_name'],
      )!,
      reason: $LocalDowntimesTable.$converterreason.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason'],
        )!,
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      status: $LocalDowntimesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      syncState: $LocalDowntimesTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      rejectionReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rejection_reason'],
      ),
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      )!,
    );
  }

  @override
  $LocalDowntimesTable createAlias(String alias) {
    return $LocalDowntimesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DowntimeReason, String, String> $converterreason =
      const EnumNameConverter<DowntimeReason>(DowntimeReason.values);
  static JsonTypeConverter2<DowntimeStatus, String, String> $converterstatus =
      const EnumNameConverter<DowntimeStatus>(DowntimeStatus.values);
  static JsonTypeConverter2<DowntimeSyncState, String, String>
  $convertersyncState = const EnumNameConverter<DowntimeSyncState>(
    DowntimeSyncState.values,
  );
}

class LocalDowntime extends DataClass implements Insertable<LocalDowntime> {
  /// Made on the phone when the downtime is reported. Also the operationId of
  /// the report, so the result of sending finds its record.
  final String localId;

  /// The id the server gave; empty until the report is accepted.
  final String? serverId;

  /// Who reported it: another user signing in on this phone never sees it.
  final String userId;
  final String machineId;

  /// Kept so the list can name the machine without a network.
  final String machineName;
  final DowntimeReason reason;
  final String? description;
  final DowntimeStatus status;
  final DowntimeSyncState syncState;

  /// Why the server refused it, to show the user.
  final String? rejectionReason;
  final DateTime openedAt;
  const LocalDowntime({
    required this.localId,
    this.serverId,
    required this.userId,
    required this.machineId,
    required this.machineName,
    required this.reason,
    this.description,
    required this.status,
    required this.syncState,
    this.rejectionReason,
    required this.openedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    map['user_id'] = Variable<String>(userId);
    map['machine_id'] = Variable<String>(machineId);
    map['machine_name'] = Variable<String>(machineName);
    {
      map['reason'] = Variable<String>(
        $LocalDowntimesTable.$converterreason.toSql(reason),
      );
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    {
      map['status'] = Variable<String>(
        $LocalDowntimesTable.$converterstatus.toSql(status),
      );
    }
    {
      map['sync_state'] = Variable<String>(
        $LocalDowntimesTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || rejectionReason != null) {
      map['rejection_reason'] = Variable<String>(rejectionReason);
    }
    map['opened_at'] = Variable<DateTime>(openedAt);
    return map;
  }

  LocalDowntimesCompanion toCompanion(bool nullToAbsent) {
    return LocalDowntimesCompanion(
      localId: Value(localId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      userId: Value(userId),
      machineId: Value(machineId),
      machineName: Value(machineName),
      reason: Value(reason),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      syncState: Value(syncState),
      rejectionReason: rejectionReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectionReason),
      openedAt: Value(openedAt),
    );
  }

  factory LocalDowntime.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalDowntime(
      localId: serializer.fromJson<String>(json['localId']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      userId: serializer.fromJson<String>(json['userId']),
      machineId: serializer.fromJson<String>(json['machineId']),
      machineName: serializer.fromJson<String>(json['machineName']),
      reason: $LocalDowntimesTable.$converterreason.fromJson(
        serializer.fromJson<String>(json['reason']),
      ),
      description: serializer.fromJson<String?>(json['description']),
      status: $LocalDowntimesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      syncState: $LocalDowntimesTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      rejectionReason: serializer.fromJson<String?>(json['rejectionReason']),
      openedAt: serializer.fromJson<DateTime>(json['openedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'serverId': serializer.toJson<String?>(serverId),
      'userId': serializer.toJson<String>(userId),
      'machineId': serializer.toJson<String>(machineId),
      'machineName': serializer.toJson<String>(machineName),
      'reason': serializer.toJson<String>(
        $LocalDowntimesTable.$converterreason.toJson(reason),
      ),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(
        $LocalDowntimesTable.$converterstatus.toJson(status),
      ),
      'syncState': serializer.toJson<String>(
        $LocalDowntimesTable.$convertersyncState.toJson(syncState),
      ),
      'rejectionReason': serializer.toJson<String?>(rejectionReason),
      'openedAt': serializer.toJson<DateTime>(openedAt),
    };
  }

  LocalDowntime copyWith({
    String? localId,
    Value<String?> serverId = const Value.absent(),
    String? userId,
    String? machineId,
    String? machineName,
    DowntimeReason? reason,
    Value<String?> description = const Value.absent(),
    DowntimeStatus? status,
    DowntimeSyncState? syncState,
    Value<String?> rejectionReason = const Value.absent(),
    DateTime? openedAt,
  }) => LocalDowntime(
    localId: localId ?? this.localId,
    serverId: serverId.present ? serverId.value : this.serverId,
    userId: userId ?? this.userId,
    machineId: machineId ?? this.machineId,
    machineName: machineName ?? this.machineName,
    reason: reason ?? this.reason,
    description: description.present ? description.value : this.description,
    status: status ?? this.status,
    syncState: syncState ?? this.syncState,
    rejectionReason: rejectionReason.present
        ? rejectionReason.value
        : this.rejectionReason,
    openedAt: openedAt ?? this.openedAt,
  );
  LocalDowntime copyWithCompanion(LocalDowntimesCompanion data) {
    return LocalDowntime(
      localId: data.localId.present ? data.localId.value : this.localId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      userId: data.userId.present ? data.userId.value : this.userId,
      machineId: data.machineId.present ? data.machineId.value : this.machineId,
      machineName: data.machineName.present
          ? data.machineName.value
          : this.machineName,
      reason: data.reason.present ? data.reason.value : this.reason,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      rejectionReason: data.rejectionReason.present
          ? data.rejectionReason.value
          : this.rejectionReason,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalDowntime(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('userId: $userId, ')
          ..write('machineId: $machineId, ')
          ..write('machineName: $machineName, ')
          ..write('reason: $reason, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('syncState: $syncState, ')
          ..write('rejectionReason: $rejectionReason, ')
          ..write('openedAt: $openedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    serverId,
    userId,
    machineId,
    machineName,
    reason,
    description,
    status,
    syncState,
    rejectionReason,
    openedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDowntime &&
          other.localId == this.localId &&
          other.serverId == this.serverId &&
          other.userId == this.userId &&
          other.machineId == this.machineId &&
          other.machineName == this.machineName &&
          other.reason == this.reason &&
          other.description == this.description &&
          other.status == this.status &&
          other.syncState == this.syncState &&
          other.rejectionReason == this.rejectionReason &&
          other.openedAt == this.openedAt);
}

class LocalDowntimesCompanion extends UpdateCompanion<LocalDowntime> {
  final Value<String> localId;
  final Value<String?> serverId;
  final Value<String> userId;
  final Value<String> machineId;
  final Value<String> machineName;
  final Value<DowntimeReason> reason;
  final Value<String?> description;
  final Value<DowntimeStatus> status;
  final Value<DowntimeSyncState> syncState;
  final Value<String?> rejectionReason;
  final Value<DateTime> openedAt;
  final Value<int> rowid;
  const LocalDowntimesCompanion({
    this.localId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.userId = const Value.absent(),
    this.machineId = const Value.absent(),
    this.machineName = const Value.absent(),
    this.reason = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectionReason = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalDowntimesCompanion.insert({
    required String localId,
    this.serverId = const Value.absent(),
    required String userId,
    required String machineId,
    required String machineName,
    required DowntimeReason reason,
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rejectionReason = const Value.absent(),
    required DateTime openedAt,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       userId = Value(userId),
       machineId = Value(machineId),
       machineName = Value(machineName),
       reason = Value(reason),
       openedAt = Value(openedAt);
  static Insertable<LocalDowntime> custom({
    Expression<String>? localId,
    Expression<String>? serverId,
    Expression<String>? userId,
    Expression<String>? machineId,
    Expression<String>? machineName,
    Expression<String>? reason,
    Expression<String>? description,
    Expression<String>? status,
    Expression<String>? syncState,
    Expression<String>? rejectionReason,
    Expression<DateTime>? openedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (serverId != null) 'server_id': serverId,
      if (userId != null) 'user_id': userId,
      if (machineId != null) 'machine_id': machineId,
      if (machineName != null) 'machine_name': machineName,
      if (reason != null) 'reason': reason,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (syncState != null) 'sync_state': syncState,
      if (rejectionReason != null) 'rejection_reason': rejectionReason,
      if (openedAt != null) 'opened_at': openedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalDowntimesCompanion copyWith({
    Value<String>? localId,
    Value<String?>? serverId,
    Value<String>? userId,
    Value<String>? machineId,
    Value<String>? machineName,
    Value<DowntimeReason>? reason,
    Value<String?>? description,
    Value<DowntimeStatus>? status,
    Value<DowntimeSyncState>? syncState,
    Value<String?>? rejectionReason,
    Value<DateTime>? openedAt,
    Value<int>? rowid,
  }) {
    return LocalDowntimesCompanion(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      userId: userId ?? this.userId,
      machineId: machineId ?? this.machineId,
      machineName: machineName ?? this.machineName,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      status: status ?? this.status,
      syncState: syncState ?? this.syncState,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      openedAt: openedAt ?? this.openedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (machineId.present) {
      map['machine_id'] = Variable<String>(machineId.value);
    }
    if (machineName.present) {
      map['machine_name'] = Variable<String>(machineName.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(
        $LocalDowntimesTable.$converterreason.toSql(reason.value),
      );
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $LocalDowntimesTable.$converterstatus.toSql(status.value),
      );
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $LocalDowntimesTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (rejectionReason.present) {
      map['rejection_reason'] = Variable<String>(rejectionReason.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalDowntimesCompanion(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('userId: $userId, ')
          ..write('machineId: $machineId, ')
          ..write('machineName: $machineName, ')
          ..write('reason: $reason, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('syncState: $syncState, ')
          ..write('rejectionReason: $rejectionReason, ')
          ..write('openedAt: $openedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedMachinesTable extends CachedMachines
    with TableInfo<$CachedMachinesTable, CachedMachine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMachinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _factoryIdMeta = const VerificationMeta(
    'factoryId',
  );
  @override
  late final GeneratedColumn<String> factoryId = GeneratedColumn<String>(
    'factory_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineIdMeta = const VerificationMeta('lineId');
  @override
  late final GeneratedColumn<String> lineId = GeneratedColumn<String>(
    'line_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qrCodeMeta = const VerificationMeta('qrCode');
  @override
  late final GeneratedColumn<String> qrCode = GeneratedColumn<String>(
    'qr_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    factoryId,
    lineId,
    name,
    code,
    qrCode,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_machines';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMachine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('factory_id')) {
      context.handle(
        _factoryIdMeta,
        factoryId.isAcceptableOrUnknown(data['factory_id']!, _factoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_factoryIdMeta);
    }
    if (data.containsKey('line_id')) {
      context.handle(
        _lineIdMeta,
        lineId.isAcceptableOrUnknown(data['line_id']!, _lineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lineIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('qr_code')) {
      context.handle(
        _qrCodeMeta,
        qrCode.isAcceptableOrUnknown(data['qr_code']!, _qrCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_qrCodeMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedMachine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMachine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      factoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}factory_id'],
      )!,
      lineId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}line_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      qrCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}qr_code'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedMachinesTable createAlias(String alias) {
    return $CachedMachinesTable(attachedDatabase, alias);
  }
}

class CachedMachine extends DataClass implements Insertable<CachedMachine> {
  final String id;
  final String factoryId;
  final String lineId;
  final String name;

  /// Short code printed on the machine, e.g. "PR-01".
  final String code;

  /// The code on the machine's QR label.
  final String qrCode;
  final DateTime cachedAt;
  const CachedMachine({
    required this.id,
    required this.factoryId,
    required this.lineId,
    required this.name,
    required this.code,
    required this.qrCode,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['factory_id'] = Variable<String>(factoryId);
    map['line_id'] = Variable<String>(lineId);
    map['name'] = Variable<String>(name);
    map['code'] = Variable<String>(code);
    map['qr_code'] = Variable<String>(qrCode);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedMachinesCompanion toCompanion(bool nullToAbsent) {
    return CachedMachinesCompanion(
      id: Value(id),
      factoryId: Value(factoryId),
      lineId: Value(lineId),
      name: Value(name),
      code: Value(code),
      qrCode: Value(qrCode),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedMachine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMachine(
      id: serializer.fromJson<String>(json['id']),
      factoryId: serializer.fromJson<String>(json['factoryId']),
      lineId: serializer.fromJson<String>(json['lineId']),
      name: serializer.fromJson<String>(json['name']),
      code: serializer.fromJson<String>(json['code']),
      qrCode: serializer.fromJson<String>(json['qrCode']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'factoryId': serializer.toJson<String>(factoryId),
      'lineId': serializer.toJson<String>(lineId),
      'name': serializer.toJson<String>(name),
      'code': serializer.toJson<String>(code),
      'qrCode': serializer.toJson<String>(qrCode),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedMachine copyWith({
    String? id,
    String? factoryId,
    String? lineId,
    String? name,
    String? code,
    String? qrCode,
    DateTime? cachedAt,
  }) => CachedMachine(
    id: id ?? this.id,
    factoryId: factoryId ?? this.factoryId,
    lineId: lineId ?? this.lineId,
    name: name ?? this.name,
    code: code ?? this.code,
    qrCode: qrCode ?? this.qrCode,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedMachine copyWithCompanion(CachedMachinesCompanion data) {
    return CachedMachine(
      id: data.id.present ? data.id.value : this.id,
      factoryId: data.factoryId.present ? data.factoryId.value : this.factoryId,
      lineId: data.lineId.present ? data.lineId.value : this.lineId,
      name: data.name.present ? data.name.value : this.name,
      code: data.code.present ? data.code.value : this.code,
      qrCode: data.qrCode.present ? data.qrCode.value : this.qrCode,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMachine(')
          ..write('id: $id, ')
          ..write('factoryId: $factoryId, ')
          ..write('lineId: $lineId, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('qrCode: $qrCode, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, factoryId, lineId, name, code, qrCode, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMachine &&
          other.id == this.id &&
          other.factoryId == this.factoryId &&
          other.lineId == this.lineId &&
          other.name == this.name &&
          other.code == this.code &&
          other.qrCode == this.qrCode &&
          other.cachedAt == this.cachedAt);
}

class CachedMachinesCompanion extends UpdateCompanion<CachedMachine> {
  final Value<String> id;
  final Value<String> factoryId;
  final Value<String> lineId;
  final Value<String> name;
  final Value<String> code;
  final Value<String> qrCode;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedMachinesCompanion({
    this.id = const Value.absent(),
    this.factoryId = const Value.absent(),
    this.lineId = const Value.absent(),
    this.name = const Value.absent(),
    this.code = const Value.absent(),
    this.qrCode = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMachinesCompanion.insert({
    required String id,
    required String factoryId,
    required String lineId,
    required String name,
    required String code,
    required String qrCode,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       factoryId = Value(factoryId),
       lineId = Value(lineId),
       name = Value(name),
       code = Value(code),
       qrCode = Value(qrCode),
       cachedAt = Value(cachedAt);
  static Insertable<CachedMachine> custom({
    Expression<String>? id,
    Expression<String>? factoryId,
    Expression<String>? lineId,
    Expression<String>? name,
    Expression<String>? code,
    Expression<String>? qrCode,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (factoryId != null) 'factory_id': factoryId,
      if (lineId != null) 'line_id': lineId,
      if (name != null) 'name': name,
      if (code != null) 'code': code,
      if (qrCode != null) 'qr_code': qrCode,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMachinesCompanion copyWith({
    Value<String>? id,
    Value<String>? factoryId,
    Value<String>? lineId,
    Value<String>? name,
    Value<String>? code,
    Value<String>? qrCode,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedMachinesCompanion(
      id: id ?? this.id,
      factoryId: factoryId ?? this.factoryId,
      lineId: lineId ?? this.lineId,
      name: name ?? this.name,
      code: code ?? this.code,
      qrCode: qrCode ?? this.qrCode,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (factoryId.present) {
      map['factory_id'] = Variable<String>(factoryId.value);
    }
    if (lineId.present) {
      map['line_id'] = Variable<String>(lineId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (qrCode.present) {
      map['qr_code'] = Variable<String>(qrCode.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMachinesCompanion(')
          ..write('id: $id, ')
          ..write('factoryId: $factoryId, ')
          ..write('lineId: $lineId, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('qrCode: $qrCode, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $OutboxOperationsTable outboxOperations = $OutboxOperationsTable(
    this,
  );
  late final $LocalDowntimesTable localDowntimes = $LocalDowntimesTable(this);
  late final $CachedMachinesTable cachedMachines = $CachedMachinesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    outboxOperations,
    localDowntimes,
    cachedMachines,
  ];
}

typedef $$OutboxOperationsTableCreateCompanionBuilder =
    OutboxOperationsCompanion Function({
      Value<int> sequence,
      required String operationId,
      required String userId,
      required String method,
      required String path,
      Value<String?> body,
      Value<String?> entityId,
      Value<OutboxStatus> status,
      Value<int> attempts,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      required DateTime createdAt,
    });
typedef $$OutboxOperationsTableUpdateCompanionBuilder =
    OutboxOperationsCompanion Function({
      Value<int> sequence,
      Value<String> operationId,
      Value<String> userId,
      Value<String> method,
      Value<String> path,
      Value<String?> body,
      Value<String?> entityId,
      Value<OutboxStatus> status,
      Value<int> attempts,
      Value<DateTime?> nextAttemptAt,
      Value<String?> lastError,
      Value<DateTime> createdAt,
    });

class $$OutboxOperationsTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTable> {
  $$OutboxOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OutboxStatus, OutboxStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxOperationsTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTable> {
  $$OutboxOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxOperationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTable> {
  $$OutboxOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OutboxStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OutboxOperationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxOperationsTable,
          OutboxOperation,
          $$OutboxOperationsTableFilterComposer,
          $$OutboxOperationsTableOrderingComposer,
          $$OutboxOperationsTableAnnotationComposer,
          $$OutboxOperationsTableCreateCompanionBuilder,
          $$OutboxOperationsTableUpdateCompanionBuilder,
          (
            OutboxOperation,
            BaseReferences<
              _$AppDatabase,
              $OutboxOperationsTable,
              OutboxOperation
            >,
          ),
          OutboxOperation,
          PrefetchHooks Function()
        > {
  $$OutboxOperationsTableTableManager(
    _$AppDatabase db,
    $OutboxOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                Value<String> operationId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<String?> entityId = const Value.absent(),
                Value<OutboxStatus> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => OutboxOperationsCompanion(
                sequence: sequence,
                operationId: operationId,
                userId: userId,
                method: method,
                path: path,
                body: body,
                entityId: entityId,
                status: status,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> sequence = const Value.absent(),
                required String operationId,
                required String userId,
                required String method,
                required String path,
                Value<String?> body = const Value.absent(),
                Value<String?> entityId = const Value.absent(),
                Value<OutboxStatus> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required DateTime createdAt,
              }) => OutboxOperationsCompanion.insert(
                sequence: sequence,
                operationId: operationId,
                userId: userId,
                method: method,
                path: path,
                body: body,
                entityId: entityId,
                status: status,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxOperationsTable, OutboxOperation>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OutboxOperationsTable,
                    OutboxOperation
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxOperationsTable,
      OutboxOperation,
      $$OutboxOperationsTableFilterComposer,
      $$OutboxOperationsTableOrderingComposer,
      $$OutboxOperationsTableAnnotationComposer,
      $$OutboxOperationsTableCreateCompanionBuilder,
      $$OutboxOperationsTableUpdateCompanionBuilder,
      (
        OutboxOperation,
        BaseReferences<_$AppDatabase, $OutboxOperationsTable, OutboxOperation>,
      ),
      OutboxOperation,
      PrefetchHooks Function()
    >;
typedef $$LocalDowntimesTableCreateCompanionBuilder =
    LocalDowntimesCompanion Function({
      required String localId,
      Value<String?> serverId,
      required String userId,
      required String machineId,
      required String machineName,
      required DowntimeReason reason,
      Value<String?> description,
      Value<DowntimeStatus> status,
      Value<DowntimeSyncState> syncState,
      Value<String?> rejectionReason,
      required DateTime openedAt,
      Value<int> rowid,
    });
typedef $$LocalDowntimesTableUpdateCompanionBuilder =
    LocalDowntimesCompanion Function({
      Value<String> localId,
      Value<String?> serverId,
      Value<String> userId,
      Value<String> machineId,
      Value<String> machineName,
      Value<DowntimeReason> reason,
      Value<String?> description,
      Value<DowntimeStatus> status,
      Value<DowntimeSyncState> syncState,
      Value<String?> rejectionReason,
      Value<DateTime> openedAt,
      Value<int> rowid,
    });

class $$LocalDowntimesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalDowntimesTable> {
  $$LocalDowntimesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get machineId => $composableBuilder(
    column: $table.machineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DowntimeReason, DowntimeReason, String>
  get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DowntimeStatus, DowntimeStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DowntimeSyncState, DowntimeSyncState, String>
  get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get rejectionReason => $composableBuilder(
    column: $table.rejectionReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalDowntimesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalDowntimesTable> {
  $$LocalDowntimesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get machineId => $composableBuilder(
    column: $table.machineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rejectionReason => $composableBuilder(
    column: $table.rejectionReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalDowntimesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalDowntimesTable> {
  $$LocalDowntimesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get machineId =>
      $composableBuilder(column: $table.machineId, builder: (column) => column);

  GeneratedColumn<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DowntimeReason, String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DowntimeStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DowntimeSyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get rejectionReason => $composableBuilder(
    column: $table.rejectionReason,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);
}

class $$LocalDowntimesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalDowntimesTable,
          LocalDowntime,
          $$LocalDowntimesTableFilterComposer,
          $$LocalDowntimesTableOrderingComposer,
          $$LocalDowntimesTableAnnotationComposer,
          $$LocalDowntimesTableCreateCompanionBuilder,
          $$LocalDowntimesTableUpdateCompanionBuilder,
          (
            LocalDowntime,
            BaseReferences<_$AppDatabase, $LocalDowntimesTable, LocalDowntime>,
          ),
          LocalDowntime,
          PrefetchHooks Function()
        > {
  $$LocalDowntimesTableTableManager(
    _$AppDatabase db,
    $LocalDowntimesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalDowntimesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalDowntimesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalDowntimesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> machineId = const Value.absent(),
                Value<String> machineName = const Value.absent(),
                Value<DowntimeReason> reason = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DowntimeStatus> status = const Value.absent(),
                Value<DowntimeSyncState> syncState = const Value.absent(),
                Value<String?> rejectionReason = const Value.absent(),
                Value<DateTime> openedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalDowntimesCompanion(
                localId: localId,
                serverId: serverId,
                userId: userId,
                machineId: machineId,
                machineName: machineName,
                reason: reason,
                description: description,
                status: status,
                syncState: syncState,
                rejectionReason: rejectionReason,
                openedAt: openedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String?> serverId = const Value.absent(),
                required String userId,
                required String machineId,
                required String machineName,
                required DowntimeReason reason,
                Value<String?> description = const Value.absent(),
                Value<DowntimeStatus> status = const Value.absent(),
                Value<DowntimeSyncState> syncState = const Value.absent(),
                Value<String?> rejectionReason = const Value.absent(),
                required DateTime openedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalDowntimesCompanion.insert(
                localId: localId,
                serverId: serverId,
                userId: userId,
                machineId: machineId,
                machineName: machineName,
                reason: reason,
                description: description,
                status: status,
                syncState: syncState,
                rejectionReason: rejectionReason,
                openedAt: openedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalDowntimesTable, LocalDowntime>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalDowntimesTable,
                    LocalDowntime
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalDowntimesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalDowntimesTable,
      LocalDowntime,
      $$LocalDowntimesTableFilterComposer,
      $$LocalDowntimesTableOrderingComposer,
      $$LocalDowntimesTableAnnotationComposer,
      $$LocalDowntimesTableCreateCompanionBuilder,
      $$LocalDowntimesTableUpdateCompanionBuilder,
      (
        LocalDowntime,
        BaseReferences<_$AppDatabase, $LocalDowntimesTable, LocalDowntime>,
      ),
      LocalDowntime,
      PrefetchHooks Function()
    >;
typedef $$CachedMachinesTableCreateCompanionBuilder =
    CachedMachinesCompanion Function({
      required String id,
      required String factoryId,
      required String lineId,
      required String name,
      required String code,
      required String qrCode,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedMachinesTableUpdateCompanionBuilder =
    CachedMachinesCompanion Function({
      Value<String> id,
      Value<String> factoryId,
      Value<String> lineId,
      Value<String> name,
      Value<String> code,
      Value<String> qrCode,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedMachinesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedMachinesTable> {
  $$CachedMachinesTableFilterComposer({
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

  ColumnFilters<String> get factoryId => $composableBuilder(
    column: $table.factoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lineId => $composableBuilder(
    column: $table.lineId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qrCode => $composableBuilder(
    column: $table.qrCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMachinesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedMachinesTable> {
  $$CachedMachinesTableOrderingComposer({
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

  ColumnOrderings<String> get factoryId => $composableBuilder(
    column: $table.factoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lineId => $composableBuilder(
    column: $table.lineId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qrCode => $composableBuilder(
    column: $table.qrCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMachinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedMachinesTable> {
  $$CachedMachinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get factoryId =>
      $composableBuilder(column: $table.factoryId, builder: (column) => column);

  GeneratedColumn<String> get lineId =>
      $composableBuilder(column: $table.lineId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get qrCode =>
      $composableBuilder(column: $table.qrCode, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedMachinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedMachinesTable,
          CachedMachine,
          $$CachedMachinesTableFilterComposer,
          $$CachedMachinesTableOrderingComposer,
          $$CachedMachinesTableAnnotationComposer,
          $$CachedMachinesTableCreateCompanionBuilder,
          $$CachedMachinesTableUpdateCompanionBuilder,
          (
            CachedMachine,
            BaseReferences<_$AppDatabase, $CachedMachinesTable, CachedMachine>,
          ),
          CachedMachine,
          PrefetchHooks Function()
        > {
  $$CachedMachinesTableTableManager(
    _$AppDatabase db,
    $CachedMachinesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMachinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedMachinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedMachinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> factoryId = const Value.absent(),
                Value<String> lineId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> qrCode = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMachinesCompanion(
                id: id,
                factoryId: factoryId,
                lineId: lineId,
                name: name,
                code: code,
                qrCode: qrCode,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String factoryId,
                required String lineId,
                required String name,
                required String code,
                required String qrCode,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMachinesCompanion.insert(
                id: id,
                factoryId: factoryId,
                lineId: lineId,
                name: name,
                code: code,
                qrCode: qrCode,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedMachinesTable, CachedMachine>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedMachinesTable,
                    CachedMachine
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMachinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedMachinesTable,
      CachedMachine,
      $$CachedMachinesTableFilterComposer,
      $$CachedMachinesTableOrderingComposer,
      $$CachedMachinesTableAnnotationComposer,
      $$CachedMachinesTableCreateCompanionBuilder,
      $$CachedMachinesTableUpdateCompanionBuilder,
      (
        CachedMachine,
        BaseReferences<_$AppDatabase, $CachedMachinesTable, CachedMachine>,
      ),
      CachedMachine,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$OutboxOperationsTableTableManager get outboxOperations =>
      $$OutboxOperationsTableTableManager(_db, _db.outboxOperations);
  $$LocalDowntimesTableTableManager get localDowntimes =>
      $$LocalDowntimesTableTableManager(_db, _db.localDowntimes);
  $$CachedMachinesTableTableManager get cachedMachines =>
      $$CachedMachinesTableTableManager(_db, _db.cachedMachines);
}
