import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:alarm_poc/features/alarm_test/data/models/trial.dart';
import 'package:alarm_poc/features/alarm_test/data/repositories/log_repository.dart';
import 'package:flutter_test/flutter_test.dart';

Trial buildTrial(String id, {DateTime? createdAt}) {
  final created = createdAt ?? DateTime(2026, 12, 11, 15, 50, 12);
  return Trial(
    id: id,
    createdAt: created,
    kind: TrialKind.alarm,
    delayMinutes: 2,
    scheduledAt: created.add(const Duration(minutes: 2)),
    conditions: const TrialConditions(appClosed: true, screenLocked: true),
    permissions: const TrialPermissions(
      notifications: true,
      exactAlarm: true,
      ignoreBatteryOptimizations: false,
    ),
    device: const TrialDevice(
      manufacturer: 'samsung',
      model: 'SM-A546E',
      androidRelease: '15',
      sdkInt: 35,
    ),
  );
}

/// Roda em um isolate separado: marca como disparados os testes cujos ids
/// recebeu. Reproduz o callback do AlarmManager escrevendo enquanto o
/// isolate da interface tambem escreve.
Future<void> fireWorker(List<Object> args) async {
  final dir = Directory(args[0] as String);
  final ids = (args[1] as List).cast<String>();
  final port = args[2] as SendPort;

  final repo = LogRepository(dir);
  for (final id in ids) {
    await repo.markFired(id, DateTime(2026, 12, 11, 15, 52, 30));
  }
  port.send(ids.length);
}

void main() {
  late Directory dir;
  late LogRepository repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('alarm_poc_log_');
    repo = LogRepository(dir);
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group('leitura basica', () {
    test('uma pasta que nao existe devolve lista vazia', () async {
      expect(await repo.readAll(), isEmpty);
    });

    test('um teste criado volta na leitura', () async {
      await repo.create(buildTrial('a'));

      final trials = await repo.readAll();

      expect(trials, hasLength(1));
      expect(trials.single.id, 'a');
      expect(trials.single.hasFired, isFalse);
      expect(trials.single.outcome, TrialOutcome.pending);
    });

    test('vem do mais recente para o mais antigo', () async {
      await repo.create(
        buildTrial('antigo', createdAt: DateTime(2026, 12, 11, 10)),
      );
      await repo.create(
        buildTrial('novo', createdAt: DateTime(2026, 12, 11, 18)),
      );

      expect(
        (await repo.readAll()).map((t) => t.id),
        ['novo', 'antigo'],
      );
    });

    test('findById acha e devolve null para id inexistente', () async {
      await repo.create(buildTrial('a'));

      expect((await repo.findById('a'))?.id, 'a');
      expect(await repo.findById('nao-existe'), isNull);
    });
  });

  group('soma dos eventos', () {
    test('criado + disparado + respondido viram um teste completo', () async {
      final fired = DateTime(2026, 12, 11, 15, 52, 45);
      final answered = DateTime(2026, 12, 11, 16);

      await repo.create(buildTrial('a'));
      await repo.markFired('a', fired);
      await repo.answer('a', TrialAnswer.late, answered);

      final trial = (await repo.readAll()).single;

      expect(trial.firedAt, fired);
      expect(trial.answeredAt, answered);
      expect(trial.userAnswer, TrialAnswer.late);
      expect(trial.outcome, TrialOutcome.late);
      // Alvo 15:52:12, disparo 15:52:45 => 33 s.
      expect(trial.measuredDelay, const Duration(seconds: 33));
    });

    test('um disparo sem o teste correspondente e ignorado', () async {
      await repo.markFired('fantasma', DateTime(2026, 12, 11, 15, 52));

      expect(await repo.readAll(), isEmpty);
    });

    test('o primeiro disparo prevalece sobre um callback repetido', () async {
      final primeiro = DateTime(2026, 12, 11, 15, 52, 13);
      final segundo = DateTime(2026, 12, 11, 16, 30);

      await repo.create(buildTrial('a'));
      await repo.markFired('a', primeiro);
      await repo.markFired('a', segundo);

      expect((await repo.readAll()).single.firedAt, primeiro);
    });
  });

  group('resistencia a arquivo estragado', () {
    test('um evento ilegivel nao leva os outros junto', () async {
      await repo.create(buildTrial('a'));
      await repo.create(buildTrial('b', createdAt: DateTime(2026, 12, 11, 9)));

      File('${repo.eventsDirectory.path}/0000000000000000001-zz-lixo.json')
          .writeAsStringSync('{ isto nao e json');

      expect((await repo.readAll()).map((t) => t.id), ['a', 'b']);
    });

    test('um evento sem tipo conhecido e ignorado', () async {
      await repo.create(buildTrial('a'));

      File('${repo.eventsDirectory.path}/0000000000000000002-zz-outro.json')
          .writeAsStringSync(jsonEncode({'type': 'teletransporte', 'trialId': 'a'}));

      expect((await repo.readAll()), hasLength(1));
    });

    test('nenhum .tmp sobra depois das escritas', () async {
      await repo.create(buildTrial('a'));
      await repo.markFired('a', DateTime(2026, 12, 11, 15, 52));

      final sobras = repo.eventsDirectory
          .listSync()
          .where((e) => e.path.endsWith('.tmp'));

      expect(sobras, isEmpty);
    });
  });

  group('exportacao', () {
    test('traz os testes e a contagem', () async {
      await repo.create(buildTrial('a'));
      await repo.markFired('a', DateTime(2026, 12, 11, 15, 52, 20));

      final json = jsonDecode(await repo.exportJson()) as Map<String, dynamic>;

      expect(json['trialCount'], 1);
      expect(json['exportedAt'], endsWith('Z'));
      expect((json['trials'] as List).single['id'], 'a');
    });
  });

  test('clear apaga tudo', () async {
    await repo.create(buildTrial('a'));
    await repo.clear();

    expect(await repo.readAll(), isEmpty);
  });

  test(
    'escrita concorrente de varios isolates nao perde nenhum disparo',
    () async {
      // O cenario real: o callback do AlarmManager grava de um isolate de
      // background enquanto a interface tambem escreve. Foi aqui que os
      // desenhos com trava de arquivo e com append falharam.
      const total = 60;
      final ids = [for (var i = 0; i < total; i++) 'teste-$i'];

      for (final id in ids) {
        await repo.create(buildTrial(id));
      }

      const workers = 6;
      const perWorker = total ~/ workers;
      final port = ReceivePort();
      for (var w = 0; w < workers; w++) {
        await Isolate.spawn(fireWorker, [
          dir.path,
          ids.sublist(w * perWorker, (w + 1) * perWorker),
          port.sendPort,
        ]);
      }

      var done = 0;
      await for (final _ in port) {
        done++;
        if (done == workers) break;
      }
      port.close();

      final trials = await repo.readAll();

      expect(trials, hasLength(total));
      expect(
        trials.where((t) => t.hasFired),
        hasLength(total),
        reason: 'todo teste agendado deve ter o instante do disparo gravado',
      );
    },
  );
}
