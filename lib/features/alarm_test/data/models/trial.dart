/// Um teste de alarme executado: o registro que a Etapa 0 existe para
/// produzir. Corresponde a tabela da secao 4 de
/// `ETAPA-0-PROVA-DE-CONCEITO.md`.
///
/// Toda data e gravada em UTC (sufixo `Z`) e devolvida em hora local.
/// `DateTime.toIso8601String()` sobre uma data local nao escreve o fuso,
/// o que tornaria o log ambiguo justamente no dado que estamos medindo.
library;

/// Como o disparo se apresenta a pessoa.
///
/// Nao confundir com o *motor*: todo teste e acordado pelo AlarmManager,
/// que roda codigo Dart e grava o [Trial.firedAt]. O que muda aqui e o
/// que a pessoa ve e ouve quando ele acorda.
enum TrialKind {
  /// Notificacao comum: aparece e toca o som curto do canal.
  notification('notification'),

  /// Tela cheia sobre o bloqueio, com o toque de alarme do sistema
  /// repetindo ate ser dispensado.
  alarm('alarm');

  const TrialKind(this.id);

  /// Chave estavel no JSON.
  ///
  /// Gravamos esta string, e nunca o indice do enum: reordenar os valores
  /// desta lista no futuro corromperia em silencio todos os testes ja
  /// registrados.
  final String id;

  static TrialKind? fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

/// A resposta da pessoa na tela 0b.
///
/// Mede a experiencia da *notificacao pura* agendada em paralelo, que nao
/// consegue gravar o proprio horario. O caminho do AlarmManager e medido
/// sozinho, pelo [Trial.firedAt].
enum TrialAnswer {
  onTime('onTime'),
  late('late'),
  missed('missed');

  const TrialAnswer(this.id);

  final String id;

  static TrialAnswer? fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

/// Como o resultado e exibido no historico: a cor do ponto a esquerda.
enum TrialOutcome {
  /// Ainda sem resposta da pessoa.
  pending,

  /// Verde.
  onTime,

  /// Ambar.
  late,

  /// Vermelho.
  missed,
}

/// Em que condicoes a pessoa disse que ia testar (os chips da tela 0a).
///
/// E uma declaracao de intencao, nao uma leitura do sistema: o app nao
/// tem como saber se a tela ficou mesmo bloqueada.
class TrialConditions {
  const TrialConditions({
    this.appClosed = false,
    this.screenLocked = false,
    this.dnd = false,
    this.batterySaver = false,
  });

  factory TrialConditions.fromJson(Map<String, dynamic> json) {
    return TrialConditions(
      appClosed: json['appClosed'] as bool? ?? false,
      screenLocked: json['screenLocked'] as bool? ?? false,
      dnd: json['dnd'] as bool? ?? false,
      batterySaver: json['batterySaver'] as bool? ?? false,
    );
  }

  final bool appClosed;
  final bool screenLocked;
  final bool dnd;
  final bool batterySaver;

  Map<String, dynamic> toJson() => {
    'appClosed': appClosed,
    'screenLocked': screenLocked,
    'dnd': dnd,
    'batterySaver': batterySaver,
  };

  /// Rotulos legiveis, na ordem dos chips da tela 0a.
  ///
  /// Vazio quer dizer que nenhuma condicao foi marcada: o teste rodou com
  /// o app aberto e a tela ligada.
  List<String> get labels => [
    if (appClosed) 'App fechado',
    if (screenLocked) 'tela bloqueada',
    if (dnd) 'Não Perturbe',
    if (batterySaver) 'economia de bateria',
  ];
}

/// As tres permissoes especiais, como estavam no instante do agendamento.
///
/// Gravar isto junto do teste e o que torna o log interpretavel depois:
/// "nao tocou" significa coisas opostas com e sem o alarme exato
/// concedido.
class TrialPermissions {
  const TrialPermissions({
    required this.notifications,
    required this.exactAlarm,
    required this.ignoreBatteryOptimizations,
  });

  factory TrialPermissions.fromJson(Map<String, dynamic> json) {
    return TrialPermissions(
      notifications: json['notifications'] as bool? ?? false,
      exactAlarm: json['exactAlarm'] as bool? ?? false,
      ignoreBatteryOptimizations:
          json['ignoreBatteryOptimizations'] as bool? ?? false,
    );
  }

  final bool notifications;
  final bool exactAlarm;
  final bool ignoreBatteryOptimizations;

  /// Verdadeiro quando o aparelho estava na condicao mais favoravel
  /// possivel. Um "nao tocou" aqui e um resultado grave.
  bool get allGranted =>
      notifications && exactAlarm && ignoreBatteryOptimizations;

  Map<String, dynamic> toJson() => {
    'notifications': notifications,
    'exactAlarm': exactAlarm,
    'ignoreBatteryOptimizations': ignoreBatteryOptimizations,
  };
}

/// Aparelho onde o teste rodou.
///
/// O comportamento de background e especifico do fabricante: sem isto, um
/// log reunindo mais de um aparelho nao diz nada.
class TrialDevice {
  const TrialDevice({
    required this.manufacturer,
    required this.model,
    required this.androidRelease,
    required this.sdkInt,
  });

  factory TrialDevice.fromJson(Map<String, dynamic> json) {
    return TrialDevice(
      manufacturer: json['manufacturer'] as String? ?? 'desconhecido',
      model: json['model'] as String? ?? 'desconhecido',
      androidRelease: json['androidRelease'] as String? ?? 'desconhecido',
      sdkInt: json['sdkInt'] as int? ?? 0,
    );
  }

  final String manufacturer;
  final String model;

  /// Versao comercial: "14", "15".
  final String androidRelease;

  /// Nivel de API: 34, 35, 36.
  final int sdkInt;

  Map<String, dynamic> toJson() => {
    'manufacturer': manufacturer,
    'model': model,
    'androidRelease': androidRelease,
    'sdkInt': sdkInt,
  };

  @override
  String toString() => '$manufacturer $model · Android $androidRelease';
}

/// Um teste, do agendamento a resposta.
class Trial {
  const Trial({
    required this.id,
    required this.createdAt,
    required this.kind,
    required this.delayMinutes,
    required this.scheduledAt,
    required this.conditions,
    required this.permissions,
    required this.device,
    this.firedAt,
    this.userAnswer,
    this.answeredAt,
  });

  factory Trial.fromJson(Map<String, dynamic> json) {
    return Trial(
      id: json['id'] as String,
      createdAt: _parseDate(json['createdAt'])!,
      kind: TrialKind.fromId(json['kind'] as String?) ?? TrialKind.notification,
      delayMinutes: json['delayMinutes'] as int? ?? 0,
      scheduledAt: _parseDate(json['scheduledAt'])!,
      conditions: TrialConditions.fromJson(
        (json['conditions'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      permissions: TrialPermissions.fromJson(
        (json['permissions'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      device: TrialDevice.fromJson(
        (json['device'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      firedAt: _parseDate(json['firedAt']),
      userAnswer: TrialAnswer.fromId(json['userAnswer'] as String?),
      answeredAt: _parseDate(json['answeredAt']),
    );
  }

  /// Identificador do teste.
  ///
  /// Tambem e a chave usada no AlarmManager, que exige um `int`: ver
  /// [alarmId].
  final String id;

  /// Quando a pessoa tocou em "Agendar teste".
  final DateTime createdAt;

  final TrialKind kind;

  /// O atraso escolhido na tela: 1, 2, 5 ou 15.
  final int delayMinutes;

  /// O instante em que o disparo **deve** acontecer.
  ///
  /// E o alvo entregue ao sistema, nao o momento do agendamento (esse e o
  /// [createdAt]). Guardamos explicitamente em vez de recalcular a partir
  /// de `createdAt + delayMinutes` porque e contra este valor que o
  /// atraso e medido, e ele precisa ser exatamente o que o AlarmManager
  /// recebeu.
  final DateTime scheduledAt;

  final TrialConditions conditions;
  final TrialPermissions permissions;
  final TrialDevice device;

  /// Quando o sistema de fato acordou o app.
  ///
  /// Gravado pelo callback do AlarmManager, em um isolate de background,
  /// mesmo com o app fechado. `null` enquanto nao disparou — ou se nunca
  /// disparou.
  final DateTime? firedAt;

  final TrialAnswer? userAnswer;
  final DateTime? answeredAt;

  /// Chave numerica para o AlarmManager, que nao aceita String.
  ///
  /// `hashCode` de uma String em Dart nao e estavel entre execucoes, por
  /// isso derivamos do proprio [createdAt], que e imutavel e unico por
  /// teste.
  int get alarmId => createdAt.microsecondsSinceEpoch.remainder(0x7FFFFFFF);

  /// Quanto o sistema atrasou: a medida central desta prova de conceito.
  ///
  /// `null` enquanto nao houver [firedAt]. Pode ser negativa por alguns
  /// milissegundos quando o sistema dispara adiantado.
  Duration? get measuredDelay => firedAt?.difference(scheduledAt);

  /// Se ja disparou.
  bool get hasFired => firedAt != null;

  /// Se a pessoa ja respondeu.
  bool get isAnswered => userAnswer != null;

  /// A cor do ponto no historico.
  ///
  /// Deriva da resposta da pessoa, e nao do [measuredDelay]: o AlarmManager
  /// pode ter acordado na hora e mesmo assim nada ter aparecido na tela —
  /// e esse descompasso e um achado, nao um erro.
  TrialOutcome get outcome => switch (userAnswer) {
    null => TrialOutcome.pending,
    TrialAnswer.onTime => TrialOutcome.onTime,
    TrialAnswer.late => TrialOutcome.late,
    TrialAnswer.missed => TrialOutcome.missed,
  };

  /// Novo [Trial] com o instante do disparo gravado.
  ///
  /// Preserva o primeiro valor: se o callback rodar duas vezes, a segunda
  /// nao sobrescreve a medida boa.
  Trial markFired(DateTime at) {
    if (firedAt != null) return this;
    return _copy(firedAt: at);
  }

  /// Novo [Trial] com a resposta da pessoa.
  Trial answer(TrialAnswer value, {required DateTime at}) =>
      _copy(userAnswer: value, answeredAt: at);

  Trial _copy({DateTime? firedAt, TrialAnswer? userAnswer, DateTime? answeredAt}) {
    return Trial(
      id: id,
      createdAt: createdAt,
      kind: kind,
      delayMinutes: delayMinutes,
      scheduledAt: scheduledAt,
      conditions: conditions,
      permissions: permissions,
      device: device,
      firedAt: firedAt ?? this.firedAt,
      userAnswer: userAnswer ?? this.userAnswer,
      answeredAt: answeredAt ?? this.answeredAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': _formatDate(createdAt),
    'kind': kind.id,
    'delayMinutes': delayMinutes,
    'scheduledAt': _formatDate(scheduledAt),
    'conditions': conditions.toJson(),
    'permissions': permissions.toJson(),
    'device': device.toJson(),
    'firedAt': _formatDate(firedAt),
    'userAnswer': userAnswer?.id,
    'answeredAt': _formatDate(answeredAt),
  };

  static String? _formatDate(DateTime? value) =>
      value?.toUtc().toIso8601String();

  static DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }
}
