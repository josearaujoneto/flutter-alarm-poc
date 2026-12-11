import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../models/trial.dart';

/// O log de testes: uma pasta de eventos, um arquivo por evento.
///
/// ## Por que nao e um unico arquivo JSON
///
/// Este log e escrito por **dois isolates**: o da interface, quando a
/// pessoa agenda ou responde, e o de background do AlarmManager, quando o
/// alarme dispara com o app fechado. Perder a medicao da madrugada por uma
/// corrida entre eles seria o pior resultado possivel desta prova de
/// conceito — e por isso dois desenhos mais obvios foram medidos e
/// descartados (medicoes de 2026-12-11, nesta maquina):
///
/// | Desenho                                   | Resultado            |
/// | ----------------------------------------- | -------------------- |
/// | Arquivo unico + `FileLock.blockingExclusive` | **Nao protege.** Travas POSIX sao por processo, e os isolates do Flutter dividem o processo: o segundo isolate recebeu a trava enquanto o primeiro ainda a segurava. |
/// | Arquivo unico + append (`FileMode.append`)   | **Perde dados.** Seis isolates gravando 200 linhas cada produziram 476 linhas de 1200, uma delas truncada. |
/// | Um arquivo por evento (este)                 | 1200 de 1200, todos integros. |
///
/// A razao de este funcionar e simples: **nenhum escritor toca o arquivo
/// de outro**. Cada evento nasce com nome unico, e o conteudo e gravado em
/// `.tmp` e renomeado — `rename` e atomico, entao nem uma queda no meio da
/// escrita deixa um arquivo pela metade.
///
/// O estado de um teste e a soma dos seus eventos, lidos em ordem
/// cronologica. Nada e sobrescrito, nunca.
class LogRepository {
  /// Recebe o diretorio em vez de descobri-lo sozinho, para que os testes
  /// usem uma pasta temporaria sem depender do path_provider.
  LogRepository(this.directory);

  final Directory directory;

  static final _random = Random();

  /// Onde os eventos vivem.
  Directory get eventsDirectory => Directory('${directory.path}/events');

  // --- Escrita ---------------------------------------------------------

  /// Registra um teste recem-agendado.
  Future<void> create(Trial trial) =>
      _append(_EventType.created, trial.id, {'trial': trial.toJson()});

  /// Registra o instante em que o sistema disparou.
  ///
  /// Chamado do isolate de background, com o app fechado.
  Future<void> markFired(String trialId, DateTime at) => _append(
    _EventType.fired,
    trialId,
    {'firedAt': at.toUtc().toIso8601String()},
  );

  /// Registra a resposta da pessoa na tela 0b.
  Future<void> answer(String trialId, TrialAnswer value, DateTime at) =>
      _append(_EventType.answered, trialId, {
        'answer': value.id,
        'answeredAt': at.toUtc().toIso8601String(),
      });

  // --- Leitura ---------------------------------------------------------

  /// Todos os testes, do mais recente para o mais antigo.
  ///
  /// Nunca lanca. Um evento ilegivel e ignorado e os demais seguem: um byte
  /// torto nao pode custar a noite inteira de medicoes.
  Future<List<Trial>> readAll() async {
    final trials = <String, Trial>{};

    for (final event in await _readEvents()) {
      final id = event.trialId;
      switch (event.type) {
        case _EventType.created:
          final payload = event.payload['trial'];
          if (payload is Map) {
            trials[id] = Trial.fromJson(payload.cast<String, dynamic>());
          }
        case _EventType.fired:
          final at = DateTime.tryParse('${event.payload['firedAt']}');
          final current = trials[id];
          if (at != null && current != null) {
            trials[id] = current.markFired(at.toLocal());
          }
        case _EventType.answered:
          final value = TrialAnswer.fromId(event.payload['answer'] as String?);
          final at = DateTime.tryParse('${event.payload['answeredAt']}');
          final current = trials[id];
          if (value != null && at != null && current != null) {
            trials[id] = current.answer(value, at: at.toLocal());
          }
      }
    }

    final result = trials.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  /// Um teste especifico, ou `null` se nao existir.
  Future<Trial?> findById(String trialId) async {
    for (final trial in await readAll()) {
      if (trial.id == trialId) return trial;
    }
    return null;
  }

  /// O log inteiro como JSON indentado, pronto para exportar.
  Future<String> exportJson() async {
    final trials = await readAll();
    return const JsonEncoder.withIndent('  ').convert({
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'trialCount': trials.length,
      'trials': [for (final trial in trials) trial.toJson()],
    });
  }

  /// Apaga tudo. Usado em teste e pelo "limpar log".
  Future<void> clear() async {
    if (eventsDirectory.existsSync()) {
      await eventsDirectory.delete(recursive: true);
    }
  }

  // --- Interno ---------------------------------------------------------

  Future<void> _append(
    _EventType type,
    String trialId,
    Map<String, dynamic> payload,
  ) async {
    await eventsDirectory.create(recursive: true);

    final now = DateTime.now().toUtc();
    final body = jsonEncode({
      'at': now.toIso8601String(),
      'type': type.id,
      'trialId': trialId,
      ...payload,
    });

    // O nome carrega o instante em microssegundos, com zeros a esquerda,
    // para que a ordem alfabetica dos arquivos seja a ordem cronologica
    // dos eventos. O sufixo aleatorio evita colisao caso dois eventos
    // caiam no mesmo microssegundo.
    final stamp = now.microsecondsSinceEpoch.toString().padLeft(19, '0');
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    final file = File('${eventsDirectory.path}/$stamp-$suffix-${type.id}.json');

    final temp = File('${file.path}.tmp');
    await temp.writeAsString(body, flush: true);
    await temp.rename(file.path);
  }

  Future<List<_Event>> _readEvents() async {
    if (!eventsDirectory.existsSync()) return [];

    final files =
        eventsDirectory
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    final events = <_Event>[];
    for (final file in files) {
      final event = _Event.tryParse(await file.readAsString());
      if (event != null) events.add(event);
    }
    return events;
  }
}

enum _EventType {
  created('created'),
  fired('fired'),
  answered('answered');

  const _EventType(this.id);

  final String id;

  static _EventType? fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

class _Event {
  const _Event({
    required this.type,
    required this.trialId,
    required this.payload,
  });

  /// `null` quando o arquivo nao e um evento legivel. Ignorar e melhor do
  /// que derrubar a leitura do log inteiro.
  static _Event? tryParse(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;

    final payload = decoded.cast<String, dynamic>();
    final type = _EventType.fromId(payload['type'] as String?);
    final trialId = payload['trialId'] as String?;
    if (type == null || trialId == null) return null;

    return _Event(type: type, trialId: trialId, payload: payload);
  }

  final _EventType type;
  final String trialId;
  final Map<String, dynamic> payload;
}
