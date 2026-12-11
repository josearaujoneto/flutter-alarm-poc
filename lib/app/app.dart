import 'package:material_ui/material_ui.dart';

import '../features/alarm_test/presentation/pages/scheduled_page.dart';
import '../features/alarm_test/presentation/pages/setup_page.dart';
import 'theme/app_theme.dart';

/// Raiz do app.
///
/// Sao duas telas e nenhuma navegacao profunda, entao rotas nomeadas do
/// proprio [MaterialApp] bastam: um roteador dedicado seria peso sem
/// contrapartida num app descartavel.
class AlarmPocApp extends StatelessWidget {
  const AlarmPocApp({super.key});

  static const setupRoute = '/';
  static const scheduledRoute = '/scheduled';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Teste de alarme',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      initialRoute: setupRoute,
      routes: {
        setupRoute: (_) => const SetupPage(),
        scheduledRoute: (_) => const ScheduledPage(),
      },
    );
  }
}
