import 'dart:convert';

import 'package:alarm_poc/features/alarm_test/data/models/trial.dart';
import 'package:flutter_test/flutter_test.dart';

Trial buildTrial({
  DateTime? firedAt,
  TrialAnswer? userAnswer,
  DateTime? answeredAt,
}) {
  final created = DateTime(2026, 12, 11, 15, 50, 12);
  return Trial(
    id: 'teste-1',
    createdAt: created,
    kind: TrialKind.alarm,
    delayMinutes: 5,
    scheduledAt: created.add(const Duration(minutes: 5)),
    conditions: const TrialConditions(appClosed: true, screenLocked: true),
    permissions: const TrialPermissions(
      notifications: true,
      exactAlarm: false,
      ignoreBatteryOptimizations: true,
    ),
    device: const TrialDevice(
      manufacturer: 'samsung',
      model: 'SM-A546E',
      androidRelease: '15',
      sdkInt: 35,
    ),
    firedAt: firedAt,
    userAnswer: userAnswer,
    answeredAt: answeredAt,
  );
}

void main() {
  group('serializacao', () {
    test('ida e volta preserva todos os campos', () {
      final original = buildTrial(
        firedAt: DateTime(2026, 12, 11, 15, 55, 15),
        userAnswer: TrialAnswer.late,
        answeredAt: DateTime(2026, 12, 11, 16, 2),
      );

      final restored = Trial.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );

      expect(restored.id, original.id);
      expect(restored.createdAt, original.createdAt);
      expect(restored.kind, original.kind);
      expect(restored.delayMinutes, original.delayMinutes);
      expect(restored.scheduledAt, original.scheduledAt);
      expect(restored.firedAt, original.firedAt);
      expect(restored.userAnswer, original.userAnswer);
      expect(restored.answeredAt, original.answeredAt);
      expect(restored.conditions.appClosed, isTrue);
      expect(restored.conditions.screenLocked, isTrue);
      expect(restored.conditions.dnd, isFalse);
      expect(restored.permissions.exactAlarm, isFalse);
      expect(restored.permissions.notifications, isTrue);
      expect(restored.device.model, 'SM-A546E');
      expect(restored.device.sdkInt, 35);
    });

    test('datas sao gravadas em UTC e lidas em hora local', () {
      final trial = buildTrial();
      final json = trial.toJson();

      // Sufixo Z: sem ele, o log seria ambiguo quanto ao fuso.
      expect(json['createdAt'], endsWith('Z'));
      expect(json['scheduledAt'], endsWith('Z'));

      final restored = Trial.fromJson(json);
      expect(restored.createdAt.isUtc, isFalse);
      expect(restored.createdAt, trial.createdAt);
    });

    test('campos ainda nao preenchidos viram null, nao string vazia', () {
      final json = buildTrial().toJson();

      expect(json['firedAt'], isNull);
      expect(json['userAnswer'], isNull);
      expect(json['answeredAt'], isNull);
    });

    test('um kind desconhecido no log nao derruba a leitura', () {
      final json = buildTrial().toJson()..['kind'] = 'modo-que-nao-existe-mais';

      expect(Trial.fromJson(json).kind, TrialKind.notification);
    });

    test('um registro antigo, sem os blocos novos, ainda e lido', () {
      final json = buildTrial().toJson()
        ..remove('conditions')
        ..remove('permissions')
        ..remove('device');

      final restored = Trial.fromJson(json);

      expect(restored.conditions.appClosed, isFalse);
      expect(restored.permissions.allGranted, isFalse);
      expect(restored.device.model, 'desconhecido');
    });
  });

  group('atraso medido', () {
    test('e a diferenca entre o disparo real e o alvo', () {
      final trial = buildTrial(
        firedAt: DateTime(2026, 12, 11, 15, 58, 10),
      );

      // Alvo 15:55:12, disparo 15:58:10 => 2 min 58 s.
      expect(trial.measuredDelay, const Duration(minutes: 2, seconds: 58));
    });

    test('e null enquanto nao disparou', () {
      expect(buildTrial().measuredDelay, isNull);
      expect(buildTrial().hasFired, isFalse);
    });

    test('aceita disparo adiantado, com duracao negativa', () {
      final trial = buildTrial(
        firedAt: DateTime(2026, 12, 11, 15, 55, 11),
      );

      expect(trial.measuredDelay, const Duration(seconds: -1));
    });
  });

  group('markFired', () {
    test('grava o instante do disparo', () {
      final at = DateTime(2026, 12, 11, 15, 55, 13);

      expect(buildTrial().markFired(at).firedAt, at);
    });

    test('um segundo disparo nao sobrescreve a primeira medida', () {
      final primeiro = DateTime(2026, 12, 11, 15, 55, 13);
      final segundo = DateTime(2026, 12, 11, 16, 30);

      final trial = buildTrial().markFired(primeiro).markFired(segundo);

      expect(trial.firedAt, primeiro);
    });
  });

  group('resultado', () {
    test('sem resposta fica pendente', () {
      expect(buildTrial().outcome, TrialOutcome.pending);
      expect(buildTrial().isAnswered, isFalse);
    });

    test('deriva da resposta da pessoa', () {
      final at = DateTime(2026, 12, 11, 16, 2);

      expect(
        buildTrial().answer(TrialAnswer.onTime, at: at).outcome,
        TrialOutcome.onTime,
      );
      expect(
        buildTrial().answer(TrialAnswer.late, at: at).outcome,
        TrialOutcome.late,
      );
      expect(
        buildTrial().answer(TrialAnswer.missed, at: at).outcome,
        TrialOutcome.missed,
      );
    });

    test('"nao tocou" convive com um disparo registrado', () {
      // O AlarmManager acordou, mas nada apareceu na tela: e um achado da
      // prova de conceito, nao um estado invalido.
      final trial = buildTrial(firedAt: DateTime(2026, 12, 11, 15, 55, 13))
          .answer(TrialAnswer.missed, at: DateTime(2026, 12, 11, 16, 2));

      expect(trial.outcome, TrialOutcome.missed);
      expect(trial.hasFired, isTrue);
      expect(trial.measuredDelay, const Duration(seconds: 1));
    });
  });

  group('alarmId', () {
    test('cabe em um int de 32 bits positivo', () {
      final id = buildTrial().alarmId;

      expect(id, greaterThanOrEqualTo(0));
      expect(id, lessThan(0x7FFFFFFF));
    });

    test('e estavel para o mesmo teste e difere entre testes', () {
      final a = buildTrial();
      final b = Trial(
        id: 'teste-2',
        createdAt: a.createdAt.add(const Duration(seconds: 1)),
        kind: TrialKind.notification,
        delayMinutes: 1,
        scheduledAt: a.scheduledAt,
        conditions: const TrialConditions(),
        permissions: const TrialPermissions(
          notifications: true,
          exactAlarm: true,
          ignoreBatteryOptimizations: true,
        ),
        device: a.device,
      );

      expect(a.alarmId, buildTrial().alarmId);
      expect(a.alarmId, isNot(b.alarmId));
    });
  });

  group('rotulos das condicoes', () {
    test('saem na ordem dos chips da tela', () {
      const conditions = TrialConditions(
        appClosed: true,
        screenLocked: true,
        batterySaver: true,
      );

      expect(conditions.labels, [
        'App fechado',
        'tela bloqueada',
        'economia de bateria',
      ]);
    });

    test('ficam vazios quando nada foi marcado', () {
      expect(const TrialConditions().labels, isEmpty);
    });
  });
}
