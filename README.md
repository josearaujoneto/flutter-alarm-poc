# flutter-alarm-poc

Prova de conceito em Flutter para responder a uma única pergunta antes de
construir o app principal de lembretes de medicação:

> Um app Flutter consegue tocar um lembrete no horário certo neste celular,
> com o app fechado, a tela bloqueada e o aparelho economizando bateria?

## Status

Etapa 0 — repositório recém-criado, ainda sem código Flutter.

## O que este app faz

- Pede e exibe o estado das permissões necessárias (notificações, alarme
  exato, ignorar economia de bateria).
- Agenda um disparo de teste — notificação ou alarme — para daqui a N minutos.
- Registra automaticamente o instante em que o sistema disparou.
- Pergunta à pessoa se tocou: na hora, atrasou ou não tocou.
- Guarda um log local dos testes e permite exportá-lo.

Fora do escopo: perfis, remédios, tratamentos, banco de dados, login e design
final.

## Resultado esperado

Um log de testes e uma decisão documentada: qual pacote usar, qual modo
(notificação ou alarme), quais permissões pedir e quais limitações aceitar.

Este é um app descartável. Apenas a classe `ReminderScheduler` é escrita para
ser copiada para o app principal.

## Como rodar

Ainda não há código. Quando houver:

```bash
flutter pub get
flutter run
```

## Licença

Ainda não definida.
